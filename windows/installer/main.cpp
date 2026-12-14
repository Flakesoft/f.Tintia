#include <windows.h>
#include <windowsx.h>
#include <objbase.h>
#include <shlobj.h>
#include <shellapi.h>
#include <wincodec.h>

#include <filesystem>
#include <fstream>
#include <string>
#include <system_error>
#include <thread>
#include <vector>

namespace fs = std::filesystem;

namespace {

constexpr wchar_t kAppName[] = L"f.Tintia";
constexpr wchar_t kExecutable[] = L"f_tintia.exe";
constexpr wchar_t kVersion[] = L"1.2.0";

constexpr wchar_t kLicenseLine[] =
    L"This software is licensed under GNU General Public License v3.0. "
    L"For more information visit gnu.org or visit LICENSE file.";

constexpr UINT kInstallFinishedMessage = WM_APP + 1;

// Layout was designed on a 1920 x 1080 canvas, everything is scaled from it.
constexpr int kDesignWidth = 1920;
constexpr int kDesignHeight = 1080;
constexpr int kBaseClientHeight = 648;
constexpr DWORD kWindowStyle =
    WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU;

// Must match the resource ids defined in installer.rc.
constexpr int kFontRegularResource = 101;
constexpr int kFontSemiBoldResource = 102;
constexpr int kLogoResource = 103;
constexpr int kSplashResource = 104;
constexpr int kPayloadResource = 105;

constexpr UINT_PTR kSplashTimerId = 1;
constexpr UINT kSplashTimerIntervalMs = 40;
constexpr UINT kSplashDurationMs = 1500;
constexpr int kSplashLogicalWidth = 640;
constexpr int kSplashLogicalHeight = 360;

const COLORREF kAccent = RGB(0, 0, 255);
const COLORREF kInk = RGB(0, 0, 0);
const COLORREF kPaper = RGB(255, 255, 255);

enum Page {
    PageWelcome = 0,
    PageLocation,
    PageInstalling,
    PageFinished,
};

HWND g_window = nullptr;
Page g_page = PageWelcome;
int g_clientHeight = kDesignHeight;
int g_fontClientHeight = 0;

HFONT g_headlineFont = nullptr;
HFONT g_bodyFont = nullptr;
HFONT g_buttonFont = nullptr;
HFONT g_smallFont = nullptr;
HFONT g_footerFont = nullptr;

bool g_hasPoppins = false;
std::vector<std::wstring> g_fontFiles;
std::wstring g_installPath;
HBITMAP g_logoBitmap = nullptr;
HBITMAP g_splashBitmap = nullptr;
HWND g_splashWindow = nullptr;
ULONGLONG g_splashShownAt = 0;

int S(int designUnits) {
    return MulDiv(designUnits, g_clientHeight, kDesignHeight);
}

RECT R(int left, int top, int right, int bottom) {
    RECT rect{S(left), S(top), S(right), S(bottom)};
    return rect;
}

bool HitTest(const RECT& rect, POINT point) {
    return point.x >= rect.left && point.x <= rect.right &&
           point.y >= rect.top && point.y <= rect.bottom;
}

RECT NextRect() {
    return R(1620, 762, 1814, 822);
}

RECT CancelRect() {
    return R(1382, 762, 1578, 822);
}

RECT LaunchRect() {
    return R(1619, 762, 1815, 822);
}

RECT ChangeLocationRect() {
    return R(780, 380, 1001, 430);
}

RECT PathFieldRect() {
    return R(780, 380, 1815, 430);
}

RECT LogoRect() {
    return R(1698, 866, 1814, 982);
}

std::wstring GetInstallerDirectory() {
    wchar_t path[MAX_PATH];

    GetModuleFileNameW(nullptr, path, MAX_PATH);

    return fs::path(path).parent_path().wstring();
}

std::wstring GetDefaultInstallPath() {
    wchar_t programFiles[MAX_PATH];

    if (SHGetFolderPathW(
            nullptr,
            CSIDL_PROGRAM_FILES,
            nullptr,
            SHGFP_TYPE_CURRENT,
            programFiles) == S_OK) {
        return std::wstring(programFiles) + L"\\f.Tintia";
    }

    return L"C:\\Program Files\\f.Tintia";
}

std::wstring GetKnownFolder(int csidl) {
    wchar_t path[MAX_PATH];

    if (SHGetFolderPathW(
            nullptr,
            csidl | CSIDL_FLAG_CREATE,
            nullptr,
            SHGFP_TYPE_CURRENT,
            path) == S_OK) {
        return path;
    }

    return std::wstring();
}

std::wstring ExtractResourceToTempFile(UINT id, const wchar_t* name) {
    HRSRC resource = FindResourceW(
        nullptr,
        MAKEINTRESOURCEW(id),
        RT_RCDATA
    );

    if (!resource) {
        return std::wstring();
    }

    HGLOBAL loaded = LoadResource(nullptr, resource);

    if (!loaded) {
        return std::wstring();
    }

    void* data = LockResource(loaded);
    const DWORD size = SizeofResource(nullptr, resource);

    if (!data || size == 0) {
        return std::wstring();
    }

    wchar_t tempDirectory[MAX_PATH];

    if (!GetTempPathW(MAX_PATH, tempDirectory)) {
        return std::wstring();
    }

    const std::wstring path =
        std::wstring(tempDirectory) + name;

    std::ofstream file(
        path,
        std::ios::binary | std::ios::trunc
    );

    if (!file) {
        return std::wstring();
    }

    file.write(
        static_cast<const char*>(data),
        static_cast<std::streamsize>(size)
    );

    file.close();

    return file ? path : std::wstring();
}

void LoadBundledFonts() {
    const struct {
        UINT id;
        const wchar_t* name;
    } fonts[] = {
        {kFontRegularResource, L"f-tintia-poppins-regular.ttf"},
        {kFontSemiBoldResource, L"f-tintia-poppins-semibold.ttf"},
    };

    for (const auto& font : fonts) {
        const std::wstring path =
            ExtractResourceToTempFile(font.id, font.name);

        if (path.empty()) {
            continue;
        }

        if (AddFontResourceExW(
                path.c_str(),
                FR_PRIVATE | FR_NOT_ENUM,
                nullptr) > 0) {
            g_fontFiles.push_back(path);
        } else {
            DeleteFileW(path.c_str());
        }
    }

    g_hasPoppins = !g_fontFiles.empty();
}

void UnloadBundledFonts() {
    for (const auto& path : g_fontFiles) {
        RemoveFontResourceExW(
            path.c_str(),
            FR_PRIVATE,
            nullptr
        );

        DeleteFileW(path.c_str());
    }

    g_fontFiles.clear();
}

void LoadLogo(HINSTANCE instance) {
    g_logoBitmap = static_cast<HBITMAP>(
        LoadImageW(
            instance,
            MAKEINTRESOURCEW(kLogoResource),
            IMAGE_BITMAP,
            0,
            0,
            LR_CREATEDIBSECTION
        )
    );
}

HFONT MakeFont(int designHeight, int weight) {
    return CreateFontW(
        -S(designHeight),
        0,
        0,
        0,
        weight,
        FALSE,
        FALSE,
        FALSE,
        DEFAULT_CHARSET,
        OUT_TT_PRECIS,
        CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY,
        DEFAULT_PITCH | FF_DONTCARE,
        g_hasPoppins ? L"Poppins" : L"Segoe UI"
    );
}

void CreateFonts() {
    g_headlineFont = MakeFont(128, FW_SEMIBOLD);
    g_bodyFont = MakeFont(32, FW_NORMAL);
    g_buttonFont = MakeFont(32, FW_NORMAL);
    g_smallFont = MakeFont(26, FW_NORMAL);
    g_footerFont = MakeFont(28, FW_NORMAL);
}

void DestroyFonts() {
    if (g_headlineFont) {
        DeleteObject(g_headlineFont);
        g_headlineFont = nullptr;
    }

    if (g_bodyFont) {
        DeleteObject(g_bodyFont);
        g_bodyFont = nullptr;
    }

    if (g_buttonFont) {
        DeleteObject(g_buttonFont);
        g_buttonFont = nullptr;
    }

    if (g_smallFont) {
        DeleteObject(g_smallFont);
        g_smallFont = nullptr;
    }

    if (g_footerFont) {
        DeleteObject(g_footerFont);
        g_footerFont = nullptr;
    }
}

void EnsureFonts() {
    if (g_headlineFont && g_fontClientHeight == g_clientHeight) {
        return;
    }

    DestroyFonts();
    CreateFonts();
    g_fontClientHeight = g_clientHeight;
}

int GetSystemDpi() {
    using GetDpiForSystemFn = UINT(WINAPI*)();
    HMODULE user32 = GetModuleHandleW(L"user32.dll");

    if (user32) {
        auto getDpi = reinterpret_cast<GetDpiForSystemFn>(
            GetProcAddress(user32, "GetDpiForSystem"));

        if (getDpi) {
            const UINT dpi = getDpi();

            if (dpi >= 96) {
                return static_cast<int>(dpi);
            }
        }
    }

    HDC screen = GetDC(nullptr);
    const int dpi =
        screen ? GetDeviceCaps(screen, LOGPIXELSY) : 96;

    if (screen) {
        ReleaseDC(nullptr, screen);
    }

    return dpi > 0 ? dpi : 96;
}

void EnableDpiAwareness() {
    using SetContextFn = BOOL(WINAPI*)(void*);
    HMODULE user32 = GetModuleHandleW(L"user32.dll");

    if (user32) {
        auto setContext = reinterpret_cast<SetContextFn>(
            GetProcAddress(user32, "SetProcessDpiAwarenessContext"));

        if (setContext &&
            setContext(
                reinterpret_cast<void*>(
                    static_cast<intptr_t>(-4)))) {
            return;
        }
    }

    SetProcessDPIAware();
}

void ComputeWindowSize(DWORD style, int& outerWidth, int& outerHeight) {
    const int dpi = GetSystemDpi();

    int clientHeight = MulDiv(kBaseClientHeight, dpi, 96);
    int clientWidth = MulDiv(kDesignWidth, clientHeight, kDesignHeight);

    RECT frame{0, 0, clientWidth, clientHeight};
    AdjustWindowRect(&frame, style, FALSE);

    const int frameWidth =
        (frame.right - frame.left) - clientWidth;
    const int frameHeight =
        (frame.bottom - frame.top) - clientHeight;

    RECT work{};

    if (SystemParametersInfoW(SPI_GETWORKAREA, 0, &work, 0)) {
        const int margin = MulDiv(16, dpi, 96);
        const int maxClientWidth =
            (work.right - work.left) - frameWidth - margin * 2;
        const int maxClientHeight =
            (work.bottom - work.top) - frameHeight - margin * 2;

        if (maxClientWidth > 0 && clientWidth > maxClientWidth) {
            clientWidth = maxClientWidth;
            clientHeight =
                MulDiv(kDesignHeight, clientWidth, kDesignWidth);
        }

        if (maxClientHeight > 0 && clientHeight > maxClientHeight) {
            clientHeight = maxClientHeight;
            clientWidth =
                MulDiv(kDesignWidth, clientHeight, kDesignHeight);
        }
    }

    if (clientWidth < 320) {
        clientWidth = 320;
    }

    if (clientHeight < 180) {
        clientHeight = 180;
    }

    outerWidth = clientWidth + frameWidth;
    outerHeight = clientHeight + frameHeight;
}

HBITMAP LoadSplashBitmap(HINSTANCE instance) {
    HRSRC resource = FindResourceW(
        instance,
        MAKEINTRESOURCEW(kSplashResource),
        RT_RCDATA
    );

    if (!resource) {
        return nullptr;
    }

    const DWORD size = SizeofResource(instance, resource);
    HGLOBAL loaded = LoadResource(instance, resource);
    void* data = loaded ? LockResource(loaded) : nullptr;

    if (!data || size == 0) {
        return nullptr;
    }

    IWICImagingFactory* factory = nullptr;

    if (FAILED(
            CoCreateInstance(
                CLSID_WICImagingFactory,
                nullptr,
                CLSCTX_INPROC_SERVER,
                IID_PPV_ARGS(&factory)
            )) ||
        !factory) {
        return nullptr;
    }

    IWICStream* stream = nullptr;
    IWICBitmapDecoder* decoder = nullptr;
    IWICBitmapFrameDecode* frame = nullptr;
    IWICFormatConverter* converter = nullptr;
    HBITMAP result = nullptr;

    HRESULT hr = factory->CreateStream(&stream);

    if (SUCCEEDED(hr) && stream) {
        hr = stream->InitializeFromMemory(
            static_cast<BYTE*>(data),
            size
        );
    }

    if (SUCCEEDED(hr) && stream) {
        hr = factory->CreateDecoderFromStream(
            stream,
            nullptr,
            WICDecodeMetadataCacheOnLoad,
            &decoder
        );
    }

    if (SUCCEEDED(hr) && decoder) {
        hr = decoder->GetFrame(0, &frame);
    }

    if (SUCCEEDED(hr) && frame) {
        hr = factory->CreateFormatConverter(&converter);
    }

    if (SUCCEEDED(hr) && converter) {
        hr = converter->Initialize(
            frame,
            GUID_WICPixelFormat24bppBGR,
            WICBitmapDitherTypeNone,
            nullptr,
            0.0,
            WICBitmapPaletteTypeCustom
        );
    }

    if (SUCCEEDED(hr) && converter) {
        UINT width = 0;
        UINT height = 0;
        hr = converter->GetSize(&width, &height);

        if (SUCCEEDED(hr) && width > 0 && height > 0) {
            const UINT stride = ((width * 3 + 3) / 4) * 4;

            BITMAPINFO info{};
            info.bmiHeader.biSize =
                static_cast<DWORD>(sizeof(BITMAPINFOHEADER));
            info.bmiHeader.biWidth = static_cast<LONG>(width);
            info.bmiHeader.biHeight = -static_cast<LONG>(height);
            info.bmiHeader.biPlanes = 1;
            info.bmiHeader.biBitCount = 24;
            info.bmiHeader.biCompression = BI_RGB;

            void* bits = nullptr;
            HDC screen = GetDC(nullptr);
            HBITMAP bitmap = CreateDIBSection(
                screen,
                &info,
                DIB_RGB_COLORS,
                &bits,
                nullptr,
                0
            );

            if (screen) {
                ReleaseDC(nullptr, screen);
            }

            if (bitmap && bits) {
                hr = converter->CopyPixels(
                    nullptr,
                    stride,
                    stride * height,
                    static_cast<BYTE*>(bits)
                );

                if (SUCCEEDED(hr)) {
                    result = bitmap;
                } else {
                    DeleteObject(bitmap);
                }
            } else if (bitmap) {
                DeleteObject(bitmap);
            }
        }
    }

    if (converter) {
        converter->Release();
    }

    if (frame) {
        frame->Release();
    }

    if (decoder) {
        decoder->Release();
    }

    if (stream) {
        stream->Release();
    }

    factory->Release();

    return result;
}

void FinishSplash() {
    if (g_splashWindow) {
        HWND window = g_splashWindow;
        g_splashWindow = nullptr;
        DestroyWindow(window);
    }

    if (g_window) {
        ShowWindow(g_window, SW_SHOWNORMAL);
        UpdateWindow(g_window);
        SetForegroundWindow(g_window);
    }
}

LRESULT CALLBACK SplashWindowProc(
    HWND window,
    UINT message,
    WPARAM wParam,
    LPARAM lParam
) {
    switch (message) {
    case WM_TIMER:
        if (wParam == kSplashTimerId) {
            if (GetTickCount64() - g_splashShownAt >=
                kSplashDurationMs) {
                FinishSplash();
            }

            return 0;
        }

        break;

    case WM_ERASEBKGND:
        return 1;

    case WM_PAINT: {
        PAINTSTRUCT paint{};
        HDC device = BeginPaint(window, &paint);

        RECT client{};
        GetClientRect(window, &client);

        const int width = client.right - client.left;
        const int height = client.bottom - client.top;

        FillRect(
            device,
            &client,
            reinterpret_cast<HBRUSH>(GetStockObject(WHITE_BRUSH))
        );

        if (g_splashBitmap && width > 0 && height > 0) {
            BITMAP info{};

            if (GetObjectW(
                    g_splashBitmap,
                    static_cast<int>(sizeof(info)),
                    &info) > 0 &&
                info.bmWidth > 0 && info.bmHeight > 0) {
                HDC source = CreateCompatibleDC(device);

                if (source) {
                    const HGDIOBJ previousBitmap =
                        SelectObject(source, g_splashBitmap);
                    const int previousMode =
                        SetStretchBltMode(device, HALFTONE);
                    POINT previousOrigin{};

                    SetBrushOrgEx(
                        device,
                        client.left,
                        client.top,
                        &previousOrigin
                    );

                    StretchBlt(
                        device,
                        client.left,
                        client.top,
                        width,
                        height,
                        source,
                        0,
                        0,
                        info.bmWidth,
                        info.bmHeight,
                        SRCCOPY
                    );

                    SetBrushOrgEx(
                        device,
                        previousOrigin.x,
                        previousOrigin.y,
                        nullptr
                    );

                    SetStretchBltMode(device, previousMode);
                    SelectObject(source, previousBitmap);
                    DeleteDC(source);
                }
            }
        }

        HPEN borderPen = CreatePen(PS_SOLID, 1, RGB(210, 210, 210));

        if (borderPen) {
            const HGDIOBJ previousPen =
                SelectObject(device, borderPen);
            const HGDIOBJ previousBrush =
                SelectObject(device, GetStockObject(NULL_BRUSH));

            Rectangle(
                device,
                client.left,
                client.top,
                client.right,
                client.bottom
            );

            SelectObject(device, previousBrush);
            SelectObject(device, previousPen);
            DeleteObject(borderPen);
        }

        EndPaint(window, &paint);

        return 0;
    }

    case WM_CLOSE:
        return 0;

    case WM_DESTROY:
        KillTimer(window, kSplashTimerId);

        if (window == g_splashWindow) {
            g_splashWindow = nullptr;

            if (g_window) {
                ShowWindow(g_window, SW_SHOWNORMAL);
                UpdateWindow(g_window);
            }
        }

        return 0;

    default:
        break;
    }

    return DefWindowProcW(window, message, wParam, lParam);
}

bool ShowSplash(HINSTANCE instance) {
    if (!g_splashBitmap) {
        g_splashBitmap = LoadSplashBitmap(instance);
    }

    if (!g_splashBitmap) {
        return false;
    }

    WNDCLASSW windowClass{};
    windowClass.lpfnWndProc = SplashWindowProc;
    windowClass.hInstance = instance;
    windowClass.lpszClassName = L"fTintiaSplashWindow";
    windowClass.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    windowClass.hbrBackground = nullptr;

    RegisterClassW(&windowClass);

    RECT workArea{};

    if (!SystemParametersInfoW(
            SPI_GETWORKAREA,
            0,
            &workArea,
            0)) {
        workArea.left = 0;
        workArea.top = 0;
        workArea.right = GetSystemMetrics(SM_CXSCREEN);
        workArea.bottom = GetSystemMetrics(SM_CYSCREEN);
    }

    const int dpi = GetSystemDpi();
    const int width = MulDiv(kSplashLogicalWidth, dpi, 96);
    const int height = MulDiv(kSplashLogicalHeight, dpi, 96);

    const int x =
        workArea.left +
        ((workArea.right - workArea.left) - width) / 2;

    const int y =
        workArea.top +
        ((workArea.bottom - workArea.top) - height) / 2;

    g_splashShownAt = GetTickCount64();
    g_splashWindow = CreateWindowExW(
        WS_EX_TOOLWINDOW | WS_EX_TOPMOST,
        L"fTintiaSplashWindow",
        L"f.Tintia Setup",
        WS_POPUP,
        x,
        y,
        width,
        height,
        nullptr,
        nullptr,
        instance,
        nullptr
    );

    if (!g_splashWindow) {
        return false;
    }

    SetTimer(
        g_splashWindow,
        kSplashTimerId,
        kSplashTimerIntervalMs,
        nullptr
    );

    ShowWindow(g_splashWindow, SW_SHOWNORMAL);
    UpdateWindow(g_splashWindow);

    return true;
}

void DestroySplash() {
    if (g_splashWindow) {
        HWND window = g_splashWindow;
        g_splashWindow = nullptr;
        DestroyWindow(window);
    }

    if (g_splashBitmap) {
        DeleteObject(g_splashBitmap);
        g_splashBitmap = nullptr;
    }
}

HFONT CloneFontAtHeight(HFONT font, int pixelHeight) {
    LOGFONTW info{};

    if (!font || pixelHeight <= 0 ||
        GetObjectW(font, sizeof(info), &info) == 0) {
        return nullptr;
    }

    info.lfHeight = -pixelHeight;

    return CreateFontIndirectW(&info);
}

void DrawTextLine(
    HDC device,
    const wchar_t* text,
    HFONT font,
    COLORREF color,
    RECT rect,
    UINT format
) {
    const int availableWidth = rect.right - rect.left;
    const int availableHeight = rect.bottom - rect.top;

    if (!text || !*text ||
        availableWidth <= 0 || availableHeight <= 0) {
        return;
    }

    const UINT singleLine =
        (format & DT_WORDBREAK) ? 0 : DT_SINGLELINE;

    // Alignment flags make DT_CALCRECT report shifted rectangles, so
    // only the wrapping and measuring flags are used while sizing.
    const UINT measureFormat =
        (format & ~(DT_CENTER | DT_RIGHT | DT_VCENTER | DT_BOTTOM)) |
        singleLine | DT_NOPREFIX | DT_CALCRECT;

    LOGFONTW baseInfo{};
    int pixelHeight = 0;

    if (font && GetObjectW(font, sizeof(baseInfo), &baseInfo) != 0) {
        pixelHeight =
            baseInfo.lfHeight < 0
                ? -baseInfo.lfHeight
                : baseInfo.lfHeight;
    }

    if (pixelHeight <= 0) {
        pixelHeight = availableHeight;
    }

    HFONT drawFont = font;
    HFONT scaledFont = nullptr;

    // Shrink the font only when the text would otherwise be clipped.
    for (int attempt = 0; attempt < 8 && pixelHeight > 8; ++attempt) {
        RECT measure{0, 0, availableWidth, availableHeight};
        const HGDIOBJ previous = SelectObject(device, drawFont);

        DrawTextW(device, text, -1, &measure, measureFormat);
        SelectObject(device, previous);

        const int neededWidth = measure.right - measure.left;
        const int neededHeight = measure.bottom - measure.top;

        if (neededWidth <= availableWidth &&
            neededHeight <= availableHeight) {
            break;
        }

        double ratio = 1.0;

        if (neededWidth > availableWidth && neededWidth > 0) {
            ratio =
                static_cast<double>(availableWidth) /
                static_cast<double>(neededWidth);
        }

        if (neededHeight > availableHeight && neededHeight > 0) {
            const double heightRatio =
                static_cast<double>(availableHeight) /
                static_cast<double>(neededHeight);

            if (heightRatio < ratio) {
                ratio = heightRatio;
            }
        }

        ratio *= 0.97;

        int smaller = static_cast<int>(
            static_cast<double>(pixelHeight) * ratio);

        if (smaller >= pixelHeight) {
            smaller = pixelHeight - 1;
        }

        if (smaller < 8) {
            smaller = 8;
        }

        HFONT next = CloneFontAtHeight(drawFont, smaller);

        if (!next) {
            break;
        }

        if (scaledFont) {
            DeleteObject(scaledFont);
        }

        scaledFont = next;
        drawFont = scaledFont;
        pixelHeight = smaller;
    }

    const HGDIOBJ previous = SelectObject(device, drawFont);

    SetBkMode(device, TRANSPARENT);
    SetTextColor(device, color);

    DrawTextW(
        device,
        text,
        -1,
        &rect,
        format | singleLine | DT_NOPREFIX
    );

    SelectObject(device, previous);

    if (scaledFont) {
        DeleteObject(scaledFont);
    }
}

void FillRectColor(HDC device, const RECT& rect, COLORREF color) {
    HBRUSH brush = CreateSolidBrush(color);

    FillRect(device, &rect, brush);

    DeleteObject(brush);
}

void DrawTextEllipsis(
    HDC device,
    const wchar_t* text,
    HFONT font,
    COLORREF color,
    RECT rect,
    UINT format
) {
    const HGDIOBJ previous = SelectObject(device, font);

    SetBkMode(device, TRANSPARENT);
    SetTextColor(device, color);

    DrawTextW(
        device,
        text,
        -1,
        &rect,
        format | DT_NOPREFIX | DT_SINGLELINE | DT_END_ELLIPSIS
    );

    SelectObject(device, previous);
}

void DrawButton(HDC device, const RECT& rect, const wchar_t* label) {
    FillRectColor(device, rect, kAccent);

    DrawTextLine(
        device,
        label,
        g_buttonFont,
        kPaper,
        rect,
        DT_CENTER | DT_VCENTER
    );
}

void DrawLogo(HDC device) {
    const RECT box = LogoRect();
    const int width = box.right - box.left;
    const int height = box.bottom - box.top;

    if (g_logoBitmap) {
        BITMAP info{};

        if (GetObjectW(g_logoBitmap, sizeof(info), &info) > 0 &&
            info.bmWidth > 0 && info.bmHeight > 0) {
            HDC source = CreateCompatibleDC(device);

            if (source) {
                const HGDIOBJ previousBitmap =
                    SelectObject(source, g_logoBitmap);
                const int previousMode =
                    SetStretchBltMode(device, HALFTONE);
                POINT previousOrigin{};

                SetBrushOrgEx(device, box.left, box.top, &previousOrigin);

                StretchBlt(
                    device,
                    box.left,
                    box.top,
                    width,
                    height,
                    source,
                    0,
                    0,
                    info.bmWidth,
                    info.bmHeight,
                    SRCCOPY
                );

                SetBrushOrgEx(
                    device,
                    previousOrigin.x,
                    previousOrigin.y,
                    nullptr
                );

                SetStretchBltMode(device, previousMode);
                SelectObject(source, previousBitmap);
                DeleteDC(source);

                return;
            }
        }
    }

    const int thickness =
        (width * 167 + 500) / 1000 > 0
            ? (width * 167 + 500) / 1000
            : 1;

    const int k =
        (thickness * 354 + 500) / 1000 > 0
            ? (thickness * 354 + 500) / 1000
            : 1;

    HBRUSH brush = CreateSolidBrush(kAccent);

    const RECT vertical{
        box.right - thickness,
        box.top,
        box.right,
        box.bottom,
    };

    const RECT horizontal{
        box.left,
        box.bottom - thickness,
        box.right,
        box.bottom,
    };

    FillRect(device, &vertical, brush);
    FillRect(device, &horizontal, brush);

    const POINT diagonal[4] = {
        {box.left - k, box.top + k},
        {box.left + k, box.top - k},
        {box.right - thickness + k, box.bottom - thickness - k},
        {box.right - thickness - k, box.bottom - thickness + k},
    };

    const HGDIOBJ previousPen =
        SelectObject(device, GetStockObject(NULL_PEN));
    const HGDIOBJ previousBrush = SelectObject(device, brush);

    Polygon(device, diagonal, 4);

    SelectObject(device, previousBrush);
    SelectObject(device, previousPen);
    DeleteObject(brush);
}

void DrawPathField(HDC device) {
    const RECT box = PathFieldRect();

    FillRectColor(device, box, kPaper);

    int borderWidth = S(3);

    if (borderWidth < 1) {
        borderWidth = 1;
    }

    HBRUSH border = CreateSolidBrush(kAccent);
    RECT frame = box;

    for (int i = 0; i < borderWidth; ++i) {
        FrameRect(device, &frame, border);
        InflateRect(&frame, -1, -1);
    }

    DeleteObject(border);

    const int dividerWidth = S(2) > 0 ? S(2) : 1;

    const RECT divider{
        S(1001),
        box.top + borderWidth,
        S(1001) + dividerWidth,
        box.bottom - borderWidth,
    };

    FillRectColor(device, divider, kAccent);

    DrawTextLine(
        device,
        L"change location",
        g_smallFont,
        kInk,
        R(800, 380, 990, 430),
        DT_LEFT | DT_VCENTER
    );

    DrawTextEllipsis(
        device,
        g_installPath.c_str(),
        g_smallFont,
        kInk,
        R(1015, 380, 1795, 430),
        DT_RIGHT | DT_VCENTER
    );
}

void PaintChrome(HDC device) {
    DrawTextLine(
        device,
        kLicenseLine,
        g_footerFont,
        kInk,
        R(180, 916, 1560, 1056),
        DT_LEFT | DT_WORDBREAK
    );

    DrawLogo(device);
}

void PaintWelcome(HDC device) {
    DrawTextLine(
        device,
        L"setup wizard",
        g_headlineFont,
        kInk,
        R(200, 80, 1812, 280),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"Welcome to Flakesoft Setup Wizard.",
        g_bodyFont,
        kInk,
        R(400, 292, 1812, 352),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"This program installs f.Tintia to your device.",
        g_bodyFont,
        kInk,
        R(400, 340, 1812, 400),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"Press \u201CNext\u201D to continue. Press \u201CCancel\u201D "
        L"to quit the installation and leave this wizard.",
        g_bodyFont,
        kInk,
        R(200, 674, 1812, 734),
        DT_RIGHT | DT_TOP
    );

    DrawButton(device, CancelRect(), L"Cancel");
    DrawButton(device, NextRect(), L"Next");

    PaintChrome(device);
}

void PaintLocation(HDC device) {
    DrawTextLine(
        device,
        L"install location",
        g_headlineFont,
        kInk,
        R(200, 80, 1812, 280),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"Select location on Your device where f.Tintia "
        L"should be installed.",
        g_bodyFont,
        kInk,
        R(300, 292, 1812, 352),
        DT_RIGHT | DT_TOP
    );

    DrawPathField(device);

    DrawTextLine(
        device,
        L"Press \u201CNext\u201D to continue. Press \u201CCancel\u201D "
        L"to quit the installation and leave this wizard.",
        g_bodyFont,
        kInk,
        R(200, 674, 1812, 734),
        DT_RIGHT | DT_TOP
    );

    DrawButton(device, CancelRect(), L"Cancel");
    DrawButton(device, NextRect(), L"Next");

    PaintChrome(device);
}

void PaintInstalling(HDC device) {
    DrawTextLine(
        device,
        L"installation in process",
        g_headlineFont,
        kInk,
        R(200, 80, 1812, 280),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"Please wait for f.Tintia to get installed on your device.",
        g_bodyFont,
        kInk,
        R(300, 292, 1812, 352),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"It is important for you not to close this wizard "
        L"during the installation.",
        g_bodyFont,
        kInk,
        R(300, 388, 1812, 448),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"Installation may take a while.",
        g_bodyFont,
        kInk,
        R(400, 484, 1812, 544),
        DT_RIGHT | DT_TOP
    );

    PaintChrome(device);
}

void PaintFinished(HDC device) {
    DrawTextLine(
        device,
        L"installed",
        g_headlineFont,
        kInk,
        R(200, 80, 1812, 280),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"f.Tintia is installed. Thank you for choosing this "
        L"product from Flakesoft!",
        g_bodyFont,
        kInk,
        R(300, 292, 1812, 352),
        DT_RIGHT | DT_TOP
    );

    DrawTextLine(
        device,
        L"Press \u201CLaunch\u201D to exit the wizard and "
        L"launch f.Tintia.",
        g_bodyFont,
        kInk,
        R(300, 674, 1812, 734),
        DT_RIGHT | DT_TOP
    );

    DrawButton(device, LaunchRect(), L"Launch");

    PaintChrome(device);
}

void PaintPage(HDC device) {
    switch (g_page) {
    case PageWelcome:
        PaintWelcome(device);
        break;

    case PageLocation:
        PaintLocation(device);
        break;

    case PageInstalling:
        PaintInstalling(device);
        break;

    case PageFinished:
        PaintFinished(device);
        break;
    }
}

bool CopyDirectory(
    const fs::path& source,
    const fs::path& destination
) {
    try {
        if (!fs::exists(source)) {
            return false;
        }

        fs::create_directories(destination);

        for (const auto& entry :
             fs::recursive_directory_iterator(source)) {

            const auto relative =
                fs::relative(entry.path(), source);

            const auto target = destination / relative;

            if (entry.is_directory()) {
                fs::create_directories(target);
            } else if (entry.is_regular_file()) {
                fs::create_directories(target.parent_path());

                fs::copy_file(
                    entry.path(),
                    target,
                    fs::copy_options::overwrite_existing
                );
            }
        }

        return true;
    } catch (...) {
        return false;
    }
}

bool HasEmbeddedPayload() {
    return FindResourceW(
        GetModuleHandleW(nullptr),
        MAKEINTRESOURCEW(kPayloadResource),
        RT_RCDATA
    ) != nullptr;
}

bool CreateTemporaryDirectory(std::wstring& path) {
    wchar_t tempPath[MAX_PATH]{};
    const DWORD tempLength = GetTempPathW(MAX_PATH, tempPath);

    if (tempLength == 0 ||
        tempLength >= static_cast<DWORD>(MAX_PATH)) {
        return false;
    }

    wchar_t tempName[MAX_PATH]{};
    const UINT uniqueName =
        GetTempFileNameW(tempPath, L"fTS", 0, tempName);

    if (uniqueName == 0) {
        return false;
    }

    DeleteFileW(tempName);

    std::error_code error;
    const bool created = fs::create_directory(tempName, error);

    if (error || !created) {
        return false;
    }

    path = tempName;
    return true;
}

bool WriteFileBytes(
    const fs::path& path,
    const void* data,
    DWORD size
) {
    HANDLE file =
        CreateFileW(
            path.c_str(),
            GENERIC_WRITE,
            0,
            nullptr,
            CREATE_ALWAYS,
            FILE_ATTRIBUTE_TEMPORARY,
            nullptr
        );

    if (file == INVALID_HANDLE_VALUE) {
        return false;
    }

    DWORD written = 0;
    const BOOL writtenOk =
        WriteFile(file, data, size, &written, nullptr);

    CloseHandle(file);

    return writtenOk && written == size;
}

bool ExtractZipWithTar(
    const fs::path& archive,
    const fs::path& destination
) {
    wchar_t systemDirectory[MAX_PATH]{};
    const UINT systemLength =
        GetSystemDirectoryW(systemDirectory, MAX_PATH);

    if (systemLength == 0 ||
        systemLength >= static_cast<UINT>(MAX_PATH)) {
        return false;
    }

    const fs::path tar =
        fs::path(systemDirectory) / L"tar.exe";

    if (!fs::exists(tar)) {
        return false;
    }

    std::wstring commandLine =
        L"\"" + tar.wstring() + L"\" -xf \"" +
        archive.wstring() + L"\" -C \"" +
        destination.wstring() + L"\"";

    STARTUPINFOW startup{};
    startup.cb = sizeof(startup);
    startup.dwFlags = STARTF_USESHOWWINDOW;
    startup.wShowWindow = SW_HIDE;

    PROCESS_INFORMATION process{};

    const BOOL started =
        CreateProcessW(
            tar.c_str(),
            commandLine.data(),
            nullptr,
            nullptr,
            FALSE,
            CREATE_NO_WINDOW,
            nullptr,
            nullptr,
            &startup,
            &process
        );

    if (!started) {
        return false;
    }

    WaitForSingleObject(process.hProcess, INFINITE);

    DWORD exitCode = 1;
    const bool finished =
        GetExitCodeProcess(process.hProcess, &exitCode) != FALSE;

    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);

    return finished && exitCode == 0;
}

bool ExtractEmbeddedPayload(const fs::path& destination) {
    HRSRC resource =
        FindResourceW(
            GetModuleHandleW(nullptr),
            MAKEINTRESOURCEW(kPayloadResource),
            RT_RCDATA
        );

    if (!resource) {
        return false;
    }

    const HINSTANCE module = GetModuleHandleW(nullptr);
    const DWORD size = SizeofResource(module, resource);
    HGLOBAL loaded = LoadResource(module, resource);
    const void* data = loaded ? LockResource(loaded) : nullptr;

    if (!data || size == 0) {
        return false;
    }

    std::wstring temporaryPath;

    if (!CreateTemporaryDirectory(temporaryPath)) {
        return false;
    }

    const fs::path temporaryRoot(temporaryPath);
    const fs::path archive = temporaryRoot / L"payload.zip";
    const fs::path extracted = temporaryRoot / L"payload";

    std::error_code error;
    fs::create_directories(extracted, error);

    bool installed = false;

    if (!error &&
        WriteFileBytes(archive, data, size) &&
        ExtractZipWithTar(archive, extracted)) {
        installed = CopyDirectory(extracted, destination);
    }

    fs::remove_all(temporaryRoot, error);

    return installed;
}

bool CreateShortcut(
    const std::wstring& target,
    const std::wstring& shortcut,
    const std::wstring& description
) {
    IShellLinkW* shellLink = nullptr;

    HRESULT result =
        CoCreateInstance(
            CLSID_ShellLink,
            nullptr,
            CLSCTX_INPROC_SERVER,
            IID_IShellLinkW,
            reinterpret_cast<void**>(&shellLink)
        );

    if (FAILED(result)) {
        return false;
    }

    shellLink->SetPath(target.c_str());
    shellLink->SetDescription(description.c_str());

    IPersistFile* persistFile = nullptr;

    result =
        shellLink->QueryInterface(
            IID_IPersistFile,
            reinterpret_cast<void**>(&persistFile)
        );

    if (SUCCEEDED(result)) {
        result = persistFile->Save(shortcut.c_str(), TRUE);

        persistFile->Release();
    }

    shellLink->Release();

    return SUCCEEDED(result);
}

bool CreateUninstallEntry(const std::wstring& installPath) {
    HKEY key = nullptr;

    const wchar_t* subKey =
        L"Software\\Microsoft\\Windows\\CurrentVersion"
        L"\\Uninstall\\f.Tintia";

    const LONG result =
        RegCreateKeyExW(
            HKEY_CURRENT_USER,
            subKey,
            0,
            nullptr,
            0,
            KEY_WRITE,
            nullptr,
            &key,
            nullptr
        );

    if (result != ERROR_SUCCESS) {
        return false;
    }

    const std::wstring uninstallPath =
        installPath + L"\\uninstall.exe";

    const std::wstring displayIcon =
        installPath + L"\\" + kExecutable;

    const auto setString = [key](
        const wchar_t* name,
        const std::wstring& value) {
        RegSetValueExW(
            key,
            name,
            0,
            REG_SZ,
            reinterpret_cast<const BYTE*>(value.c_str()),
            static_cast<DWORD>(
                (value.size() + 1) * sizeof(wchar_t)
            )
        );
    };

    setString(L"DisplayName", kAppName);
    setString(L"DisplayVersion", kVersion);
    setString(L"InstallLocation", installPath);
    setString(L"DisplayIcon", displayIcon);
    setString(L"Publisher", L"Flakesoft");
    setString(L"UninstallString", uninstallPath);

    RegCloseKey(key);

    return true;
}

bool PerformInstall(const std::wstring& destination) {
    const bool comInitialized =
        SUCCEEDED(
            CoInitializeEx(
                nullptr,
                COINIT_APARTMENTTHREADED
            )
        );

    bool installed = false;

    if (HasEmbeddedPayload()) {
        installed = ExtractEmbeddedPayload(fs::path(destination));
    } else {
        // Fallback for local builds where the payload is not embedded.
        const fs::path payload =
            fs::path(GetInstallerDirectory()) / L"payload";

        if (fs::exists(payload)) {
            installed = CopyDirectory(payload, fs::path(destination));
        }
    }

    if (installed) {
        installed =
            fs::exists(fs::path(destination) / kExecutable);
    }

    if (installed) {
        const fs::path executable =
            fs::path(destination) / kExecutable;

        const std::wstring programs = GetKnownFolder(CSIDL_PROGRAMS);

        if (!programs.empty()) {
            CreateShortcut(
                executable.wstring(),
                (fs::path(programs) / L"f.Tintia.lnk").wstring(),
                L"f.Tintia color picker"
            );
        }

        const std::wstring desktop =
            GetKnownFolder(CSIDL_DESKTOPDIRECTORY);

        if (!desktop.empty()) {
            CreateShortcut(
                executable.wstring(),
                (fs::path(desktop) / L"f.Tintia.lnk").wstring(),
                L"f.Tintia color picker"
            );
        }

        CreateUninstallEntry(destination);
    }

    if (comInitialized) {
        CoUninitialize();
    }

    return installed;
}

void Redraw() {
    InvalidateRect(g_window, nullptr, FALSE);
}

void BeginInstall() {
    g_page = PageInstalling;
    Redraw();
    UpdateWindow(g_window);

    const std::wstring destination = g_installPath;

    std::thread(
        [destination]() {
            const bool installed = PerformInstall(destination);

            PostMessageW(
                g_window,
                kInstallFinishedMessage,
                installed ? 1 : 0,
                0
            );
        }
    ).detach();
}

void ChooseInstallLocation() {
    BROWSEINFOW info{};

    info.hwndOwner = g_window;
    info.lpszTitle =
        L"Select the folder where f.Tintia should be installed.";
    info.ulFlags =
        BIF_RETURNONLYFSDIRS | BIF_NEWDIALOGSTYLE;

    PIDLIST_ABSOLUTE item = SHBrowseForFolderW(&info);

    if (!item) {
        return;
    }

    wchar_t path[MAX_PATH]{};

    if (SHGetPathFromIDListW(item, path)) {
        g_installPath = path;
        Redraw();
    }

    CoTaskMemFree(item);
}

void LaunchApplication() {
    const fs::path executable =
        fs::path(g_installPath) / kExecutable;

    ShellExecuteW(
        nullptr,
        L"open",
        executable.c_str(),
        nullptr,
        nullptr,
        SW_SHOWNORMAL
    );

    DestroyWindow(g_window);
}

void HandleClick(POINT point) {
    switch (g_page) {
    case PageWelcome: {
        const RECT next = NextRect();
        const RECT cancel = CancelRect();

        if (HitTest(next, point)) {
            g_page = PageLocation;
            Redraw();
        } else if (HitTest(cancel, point)) {
            DestroyWindow(g_window);
        }

        break;
    }

    case PageLocation: {
        const RECT change = ChangeLocationRect();
        const RECT next = NextRect();
        const RECT cancel = CancelRect();

        if (HitTest(change, point)) {
            ChooseInstallLocation();
        } else if (HitTest(next, point)) {
            BeginInstall();
        } else if (HitTest(cancel, point)) {
            DestroyWindow(g_window);
        }

        break;
    }

    case PageFinished: {
        const RECT launch = LaunchRect();

        if (HitTest(launch, point)) {
            LaunchApplication();
        }

        break;
    }

    default:
        break;
    }
}

bool IsInteractivePoint(POINT point) {
    switch (g_page) {
    case PageWelcome: {
        const RECT next = NextRect();
        const RECT cancel = CancelRect();

        return HitTest(next, point) || HitTest(cancel, point);
    }

    case PageLocation: {
        const RECT change = ChangeLocationRect();
        const RECT next = NextRect();
        const RECT cancel = CancelRect();

        return HitTest(change, point) ||
               HitTest(next, point) ||
               HitTest(cancel, point);
    }

    case PageFinished: {
        const RECT launch = LaunchRect();

        return HitTest(launch, point);
    }

    default:
        return false;
    }
}

void ActivatePrimaryAction() {
    switch (g_page) {
    case PageWelcome:
        g_page = PageLocation;
        Redraw();
        break;

    case PageLocation:
        BeginInstall();
        break;

    case PageFinished:
        LaunchApplication();
        break;

    default:
        break;
    }
}

LRESULT CALLBACK WindowProc(
    HWND window,
    UINT message,
    WPARAM wParam,
    LPARAM lParam
) {
    switch (message) {

    case WM_CREATE: {
        RECT client{};
        GetClientRect(window, &client);

        g_clientHeight =
            client.bottom > 0 ? client.bottom : kBaseClientHeight;

        EnsureFonts();

        break;
    }

    case WM_SIZE:
        if (wParam != SIZE_MINIMIZED) {
            const int height = HIWORD(lParam);

            if (height > 0 && height != g_clientHeight) {
                g_clientHeight = height;
                EnsureFonts();
                InvalidateRect(window, nullptr, FALSE);
            }
        }

        break;

    case WM_DPICHANGED: {
        const RECT* suggested =
            reinterpret_cast<const RECT*>(lParam);

        if (suggested) {
            SetWindowPos(
                window,
                nullptr,
                suggested->left,
                suggested->top,
                suggested->right - suggested->left,
                suggested->bottom - suggested->top,
                SWP_NOZORDER | SWP_NOACTIVATE
            );
        }

        return 0;
    }

    case WM_ERASEBKGND:
        return 1;

    case WM_PAINT: {
        PAINTSTRUCT paint{};
        HDC device = BeginPaint(window, &paint);

        RECT client{};
        GetClientRect(window, &client);

        const int width = client.right - client.left;
        const int height = client.bottom - client.top;

        HDC memory = CreateCompatibleDC(device);
        HBITMAP bitmap =
            CreateCompatibleBitmap(device, width, height);
        const HGDIOBJ previous =
            SelectObject(memory, bitmap);

        FillRectColor(memory, client, kPaper);
        PaintPage(memory);

        BitBlt(
            device,
            0,
            0,
            width,
            height,
            memory,
            0,
            0,
            SRCCOPY
        );

        SelectObject(memory, previous);
        DeleteObject(bitmap);
        DeleteDC(memory);

        EndPaint(window, &paint);

        return 0;
    }

    case WM_LBUTTONUP: {
        POINT point{
            GET_X_LPARAM(lParam),
            GET_Y_LPARAM(lParam),
        };

        HandleClick(point);

        return 0;
    }

    case WM_SETCURSOR:
        if (LOWORD(lParam) == HTCLIENT) {
            POINT point{};
            GetCursorPos(&point);
            ScreenToClient(window, &point);

            if (IsInteractivePoint(point)) {
                SetCursor(
                    LoadCursorW(nullptr, IDC_HAND)
                );

                return TRUE;
            }
        }

        break;

    case WM_KEYDOWN:
        if (wParam == VK_RETURN) {
            ActivatePrimaryAction();
            return 0;
        }

        if (wParam == VK_ESCAPE) {
            if (g_page != PageInstalling) {
                DestroyWindow(window);
            }

            return 0;
        }

        break;

    case WM_CLOSE:
        if (g_page == PageInstalling) {
            return 0;
        }

        break;

    case kInstallFinishedMessage:
        if (wParam != 0) {
            g_page = PageFinished;
        } else {
            MessageBoxW(
                window,
                L"f.Tintia could not be installed.\n\n"
                L"Make sure the installer file is complete and that "
                L"you can write to the selected location.",
                kAppName,
                MB_ICONERROR | MB_OK
            );

            g_page = PageLocation;
        }

        Redraw();
        return 0;

    case WM_DESTROY:
        DestroyFonts();
        g_fontClientHeight = 0;

        if (g_logoBitmap) {
            DeleteObject(g_logoBitmap);
            g_logoBitmap = nullptr;
        }

        UnloadBundledFonts();

        PostQuitMessage(0);
        break;

    default:
        break;
    }

    return DefWindowProcW(window, message, wParam, lParam);
}

} // namespace

int WINAPI wWinMain(
    HINSTANCE instance,
    HINSTANCE,
    PWSTR,
    int showCommand
) {
    EnableDpiAwareness();

    if (FAILED(
            CoInitializeEx(
                nullptr,
                COINIT_APARTMENTTHREADED
            )
        )) {
        return 1;
    }

    LoadBundledFonts();
    LoadLogo(instance);

    g_installPath = GetDefaultInstallPath();

    const wchar_t className[] = L"fTintiaInstallerWindow";

    WNDCLASSW windowClass{};

    windowClass.lpfnWndProc = WindowProc;
    windowClass.hInstance = instance;
    windowClass.lpszClassName = className;

    windowClass.hCursor =
        LoadCursor(nullptr, IDC_ARROW);

    windowClass.hbrBackground =
        reinterpret_cast<HBRUSH>(GetStockObject(WHITE_BRUSH));

    RegisterClassW(&windowClass);

    int windowWidth = 0;
    int windowHeight = 0;

    ComputeWindowSize(kWindowStyle, windowWidth, windowHeight);

    RECT workArea{};

    if (!SystemParametersInfoW(
            SPI_GETWORKAREA,
            0,
            &workArea,
            0)) {
        workArea.left = 0;
        workArea.top = 0;
        workArea.right = GetSystemMetrics(SM_CXSCREEN);
        workArea.bottom = GetSystemMetrics(SM_CYSCREEN);
    }

    const int windowX =
        workArea.left +
        ((workArea.right - workArea.left) - windowWidth) / 2;

    const int windowY =
        workArea.top +
        ((workArea.bottom - workArea.top) - windowHeight) / 2;

    g_window =
        CreateWindowExW(
            0,
            className,
            L"f.Tintia Setup",
            kWindowStyle,
            windowX,
            windowY,
            windowWidth,
            windowHeight,
            nullptr,
            nullptr,
            instance,
            nullptr
        );

    if (!g_window) {
        if (g_logoBitmap) {
            DeleteObject(g_logoBitmap);
            g_logoBitmap = nullptr;
        }

        UnloadBundledFonts();
        CoUninitialize();
        return 1;
    }

    if (!ShowSplash(instance)) {
        ShowWindow(g_window, showCommand);
        UpdateWindow(g_window);
    }

    MSG message{};

    while (
        GetMessageW(&message, nullptr, 0, 0) > 0
    ) {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }

    DestroySplash();

    CoUninitialize();

    return static_cast<int>(message.wParam);
}
