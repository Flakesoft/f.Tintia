#include "splash_window.h"

#include <flutter_windows.h>
#include <objbase.h>
#include <wincodec.h>

#include "resource.h"

namespace {

constexpr wchar_t kSplashClassName[] = L"F_TINTIA_SPLASH_WINDOW";
constexpr int kSplashLogicalWidth = 640;
constexpr int kSplashLogicalHeight = 360;
constexpr UINT_PTR kSplashTimerId = 1;
constexpr UINT kSplashTimerIntervalMs = 40;
constexpr ULONGLONG kSplashMinimumDisplayMs = 1500;

HINSTANCE g_instance = nullptr;
HWND g_splash_window = nullptr;
HWND g_main_window = nullptr;
HBITMAP g_splash_bitmap = nullptr;
ULONGLONG g_shown_at = 0;
bool g_ready = false;
bool g_class_registered = false;

HBITMAP LoadSplashBitmap(HINSTANCE instance) {
  HRSRC resource =
      FindResourceW(instance, MAKEINTRESOURCEW(IDR_SPLASH), RT_RCDATA);
  if (!resource) {
    return nullptr;
  }

  const DWORD size = SizeofResource(instance, resource);
  HGLOBAL loaded = LoadResource(instance, resource);
  void* data = loaded ? LockResource(loaded) : nullptr;
  if (!data || size == 0UL) {
    return nullptr;
  }

  IWICImagingFactory* factory = nullptr;
  const HRESULT create_result = CoCreateInstance(
      CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER,
      IID_PPV_ARGS(&factory));
  if (FAILED(create_result) || !factory) {
    return nullptr;
  }

  IWICStream* stream = nullptr;
  IWICBitmapDecoder* decoder = nullptr;
  IWICBitmapFrameDecode* frame = nullptr;
  IWICFormatConverter* converter = nullptr;
  HBITMAP result = nullptr;

  HRESULT hr = factory->CreateStream(&stream);
  if (SUCCEEDED(hr) && stream) {
    hr = stream->InitializeFromMemory(static_cast<BYTE*>(data), size);
  }
  if (SUCCEEDED(hr) && stream) {
    hr = factory->CreateDecoderFromStream(stream, nullptr,
                                          WICDecodeMetadataCacheOnLoad,
                                          &decoder);
  }
  if (SUCCEEDED(hr) && decoder) {
    hr = decoder->GetFrame(0, &frame);
  }
  if (SUCCEEDED(hr) && frame) {
    hr = factory->CreateFormatConverter(&converter);
  }
  if (SUCCEEDED(hr) && converter) {
    hr = converter->Initialize(frame, GUID_WICPixelFormat24bppBGR,
                               WICBitmapDitherTypeNone, nullptr, 0.0,
                               WICBitmapPaletteTypeCustom);
  }

  if (SUCCEEDED(hr) && converter) {
    UINT width = 0;
    UINT height = 0;
    hr = converter->GetSize(&width, &height);

    if (SUCCEEDED(hr) && width != 0u && height != 0u) {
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
      HBITMAP bitmap = CreateDIBSection(screen, &info, DIB_RGB_COLORS,
                                        &bits, nullptr, 0);
      if (screen) {
        ReleaseDC(nullptr, screen);
      }

      if (bitmap && bits) {
        hr = converter->CopyPixels(nullptr, stride, stride * height,
                                   static_cast<BYTE*>(bits));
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
  if (g_splash_window) {
    HWND window = g_splash_window;
    g_splash_window = nullptr;
    DestroyWindow(window);
  }

  if (g_main_window) {
    HWND main_window = g_main_window;
    g_main_window = nullptr;
    ShowWindow(main_window, SW_SHOWNORMAL);
    UpdateWindow(main_window);
    SetForegroundWindow(main_window);
  }
}

LRESULT CALLBACK SplashWndProc(HWND window, UINT message, WPARAM wparam,
                               LPARAM lparam) {
  switch (message) {
    case WM_TIMER:
      if (wparam == kSplashTimerId) {
        if (g_ready &&
            GetTickCount64() - g_shown_at >= kSplashMinimumDisplayMs) {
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
      const int client_width = client.right - client.left;
      const int client_height = client.bottom - client.top;

      FillRect(device, &client,
               reinterpret_cast<HBRUSH>(GetStockObject(WHITE_BRUSH)));

      if (g_splash_bitmap && client_width > 0 && client_height > 0) {
        BITMAP info{};
        if (GetObjectW(g_splash_bitmap, static_cast<int>(sizeof(info)),
                       &info) > 0 &&
            info.bmWidth > 0 && info.bmHeight > 0) {
          HDC source = CreateCompatibleDC(device);
          if (source) {
            HGDIOBJ previous_bitmap =
                SelectObject(source, g_splash_bitmap);
            const int previous_mode = SetStretchBltMode(device, HALFTONE);
            POINT previous_origin{};
            SetBrushOrgEx(device, client.left, client.top,
                          &previous_origin);

            StretchBlt(device, client.left, client.top, client_width,
                       client_height, source, 0, 0, info.bmWidth,
                       info.bmHeight, SRCCOPY);

            SetBrushOrgEx(device, previous_origin.x, previous_origin.y,
                          nullptr);
            SetStretchBltMode(device, previous_mode);
            SelectObject(source, previous_bitmap);
            DeleteDC(source);
          }
        }
      }

      HPEN border_pen = CreatePen(PS_SOLID, 1, RGB(210, 210, 210));
      if (border_pen) {
        HGDIOBJ previous_pen = SelectObject(device, border_pen);
        HGDIOBJ previous_brush =
            SelectObject(device, GetStockObject(NULL_BRUSH));
        Rectangle(device, client.left, client.top, client.right,
                  client.bottom);
        SelectObject(device, previous_brush);
        SelectObject(device, previous_pen);
        DeleteObject(border_pen);
      }

      EndPaint(window, &paint);
      return 0;
    }

    case WM_CLOSE:
      // Let the splash finish normally instead of closing early.
      return 0;

    case WM_DESTROY:
      KillTimer(window, kSplashTimerId);
      if (window == g_splash_window) {
        g_splash_window = nullptr;
        if (g_main_window) {
          HWND main_window = g_main_window;
          g_main_window = nullptr;
          ShowWindow(main_window, SW_SHOWNORMAL);
          UpdateWindow(main_window);
        }
      }
      return 0;

    default:
      break;
  }

  return DefWindowProcW(window, message, wparam, lparam);
}

}  // namespace

namespace splash {

void Show(HINSTANCE instance, HWND main_window) {
  g_instance = instance;
  g_main_window = main_window;
  g_ready = false;

  if (!g_class_registered) {
    WNDCLASSW window_class{};
    window_class.lpfnWndProc = SplashWndProc;
    window_class.hInstance = instance;
    window_class.lpszClassName = kSplashClassName;
    window_class.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    window_class.hbrBackground = nullptr;

    if (RegisterClassW(&window_class)) {
      g_class_registered = true;
    } else if (GetLastError() ==
               static_cast<DWORD>(ERROR_CLASS_ALREADY_EXISTS)) {
      g_class_registered = true;
    } else {
      return;
    }
  }

  if (!g_splash_bitmap) {
    g_splash_bitmap = LoadSplashBitmap(instance);
  }
  if (!g_splash_bitmap) {
    return;
  }

  RECT work_area{};
  if (!SystemParametersInfoW(SPI_GETWORKAREA, 0, &work_area, 0)) {
    work_area.left = 0;
    work_area.top = 0;
    work_area.right = GetSystemMetrics(SM_CXSCREEN);
    work_area.bottom = GetSystemMetrics(SM_CYSCREEN);
  }

  const POINT center{(work_area.left + work_area.right) / 2,
                     (work_area.top + work_area.bottom) / 2};
  HMONITOR monitor = MonitorFromPoint(center, MONITOR_DEFAULTTONEAREST);
  const UINT dpi = FlutterDesktopGetDpiForMonitor(monitor);
  const double scale =
      dpi != 0u ? static_cast<double>(dpi) / 96.0 : 1.0;
  const int width =
      static_cast<int>(static_cast<double>(kSplashLogicalWidth) * scale);
  const int height =
      static_cast<int>(static_cast<double>(kSplashLogicalHeight) * scale);

  g_shown_at = GetTickCount64();
  g_splash_window = CreateWindowExW(
      WS_EX_TOOLWINDOW | WS_EX_TOPMOST, kSplashClassName, L"f.Tintia",
      WS_POPUP, center.x - width / 2, center.y - height / 2, width,
      height, nullptr, nullptr, instance, nullptr);

  if (!g_splash_window) {
    return;
  }

  SetTimer(g_splash_window, kSplashTimerId, kSplashTimerIntervalMs,
           nullptr);
  ShowWindow(g_splash_window, SW_SHOWNORMAL);
  UpdateWindow(g_splash_window);
}

void NotifyReady() {
  g_ready = true;

  if (!g_splash_window) {
    FinishSplash();
    return;
  }

  if (GetTickCount64() - g_shown_at >= kSplashMinimumDisplayMs) {
    FinishSplash();
  }
}

void Close() {
  if (g_splash_window) {
    HWND window = g_splash_window;
    g_splash_window = nullptr;
    DestroyWindow(window);
  }

  if (g_splash_bitmap) {
    DeleteObject(g_splash_bitmap);
    g_splash_bitmap = nullptr;
  }

  if (g_class_registered && g_instance) {
    UnregisterClassW(kSplashClassName, g_instance);
    g_class_registered = false;
  }

  g_main_window = nullptr;
  g_ready = false;
}

}  // namespace splash
