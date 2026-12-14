#ifndef RUNNER_SPLASH_WINDOW_H_
#define RUNNER_SPLASH_WINDOW_H_

#include <windows.h>

namespace splash {

// Shows the small startup splash window centered on the primary monitor and
// remembers |main_window| so it can be shown once the app is ready. If the
// splash image cannot be loaded, the next NotifyReady() call shows the main
// window immediately.
void Show(HINSTANCE instance, HWND main_window);

// Called when the Flutter view has rendered its first frame. Keeps the splash
// visible for a short minimum duration, then closes it and shows the main
// window.
void NotifyReady();

// Destroys the splash window and releases its image, if any.
void Close();

}  // namespace splash

#endif  // RUNNER_SPLASH_WINDOW_H_
