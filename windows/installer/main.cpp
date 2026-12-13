#include <windows.h>
#include <windowsx.h>
#include <objbase.h>
#include <shlobj.h>
#include <shellapi.h>

#include <filesystem>
#include <fstream>
#include <string>
#include <thread>
#include <vector>

namespace fs = std::filesystem;

namespace {

constexpr wchar_t kAppName[] = L"f.Tintia";
constexpr wchar_t kExecutable[] = L"f_tintia.exe";
constexpr wchar_t kVersion[] = L"1.1.5";

constexpr wchar_t kLicenseLine[] =
    L"This software is licensed under GNU General Public License v3.0. "
    L"For more information visit gnu.org or visit LICENSE file.";

constexpr UINT kInstallFinishedMessage = WM_APP + 1;

// Layout was designed on a 1920 x 1080 canvas, everything is scaled from it.
constexpr int kDesignWidth = 1920;
constexpr int kDesignHeight = 1080;
constexpr int kClientHeight = 648;

// Must match the resource ids defined in installer.rc.
constexpr int kFontRegularResource = 101;
constexpr int kFontSemiBoldResource = 102;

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

HFONT g_headlineFont = nullptr;
HFONT g_bodyFont = nullptr;
HFONT g_buttonFont = nullptr;
HFONT g_smallFont = nullptr;
HFONT g_footerFont = nullptr;

bool g_hasPoppins = false;
std::vector<std::wstring> g_fontFiles;
std::wstring g_installPath;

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

void DrawTextLine(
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
        format | DT_NOPREFIX | DT_SINGLELINE
    );

    SelectObject(device, previous);
}

void FillRectColor(HDC device, const RECT& rect, COLORREF color) {
    HBRUSH brush = CreateSolidBrush(color);

    FillRect(device, &rect, brush);

    DeleteObject(brush);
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
    const RECT box = R(1700, 858, 1814, 982);
    const int thickness = S(23) > 0 ? S(23) : 1;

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

    FillRectColor(device, vertical, kAccent);
    FillRectColor(device, horizontal, kAccent);

    HPEN pen = CreatePen(PS_SOLID, thickness, kAccent);
    const HGDIOBJ previousPen = SelectObject(device, pen);

    MoveToEx(
        device,
        box.left + thickness / 2,
        box.top + thickness / 2,
        nullptr
    );

    LineTo(
        device,
        box.right - thickness,
        box.bottom - thickness
    );

    SelectObject(device, previousPen);
    DeleteObject(pen);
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

    DrawTextLine(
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
        R(180, 936, 1560, 1000),
        DT_LEFT | DT_VCENTER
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

    const fs::path payload =
        fs::path(GetInstallerDirectory()) / L"payload";

    bool installed = false;

    if (fs::exists(payload)) {
        installed = CopyDirectory(payload, fs::path(destination));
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
            client.bottom > 0 ? client.bottom : kDesignHeight;

        g_headlineFont = MakeFont(128, FW_SEMIBOLD);
        g_bodyFont = MakeFont(32, FW_NORMAL);
        g_buttonFont = MakeFont(32, FW_NORMAL);
        g_smallFont = MakeFont(26, FW_NORMAL);
        g_footerFont = MakeFont(28, FW_NORMAL);

        break;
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
                L"Make sure the installation files are available "
                L"and that you can write to the selected location.",
                kAppName,
                MB_ICONERROR | MB_OK
            );

            g_page = PageLocation;
        }

        Redraw();
        return 0;

    case WM_DESTROY:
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
    if (FAILED(
            CoInitializeEx(
                nullptr,
                COINIT_APARTMENTTHREADED
            )
        )) {
        return 1;
    }

    LoadBundledFonts();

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

    const DWORD style =
        WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU;

    RECT windowRect{
        0,
        0,
        MulDiv(kDesignWidth, kClientHeight, kDesignHeight),
        kClientHeight,
    };

    AdjustWindowRect(&windowRect, style, FALSE);

    const int windowWidth =
        windowRect.right - windowRect.left;

    const int windowHeight =
        windowRect.bottom - windowRect.top;

    const int windowX =
        (GetSystemMetrics(SM_CXSCREEN) - windowWidth) / 2;

    const int windowY =
        (GetSystemMetrics(SM_CYSCREEN) - windowHeight) / 2;

    g_window =
        CreateWindowExW(
            0,
            className,
            L"f.Tintia Setup",
            style,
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
        UnloadBundledFonts();
        CoUninitialize();
        return 1;
    }

    ShowWindow(g_window, showCommand);
    UpdateWindow(g_window);

    MSG message{};

    while (
        GetMessageW(&message, nullptr, 0, 0) > 0
    ) {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }

    CoUninitialize();

    return static_cast<int>(message.wParam);
}
