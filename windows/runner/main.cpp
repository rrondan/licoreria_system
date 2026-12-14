#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

namespace {

// What the shopkeeper reads on the window and the taskbar.
constexpr const wchar_t kWindowTitle[] = L"Licorer\u00EDa";

// Also in installer/licoreria.iss (AppMutex), which asks to close the app
// before an update: change both.
constexpr const wchar_t kInstanceMutex[] = L"LicoreriaSystem.Instance";

// How long a start waits for a window that has just been closed to finish.
constexpr DWORD kClosingTimeoutMs = 10000;

// Whether this is the only one running. Two would share the database and each
// would send the same pending prints, so a second start brings the first one to
// the front instead.
//
// The mutex is never released: it goes away with the process, also in a crash.
bool IsOnlyInstance() {
  HANDLE mutex = ::CreateMutexW(nullptr, TRUE, kInstanceMutex);
  if (mutex == nullptr || ::GetLastError() != ERROR_ALREADY_EXISTS) {
    return true;
  }
  HWND window = ::FindWindowW(Win32Window::kClassName, kWindowTitle);
  if (window == nullptr) {
    // Its window is gone and the process is still finishing. Or it is not there
    // yet, and the wait runs out.
    return ::WaitForSingleObject(mutex, kClosingTimeoutMs) != WAIT_TIMEOUT;
  }
  // Until its first frame it is hidden, and it will show itself.
  if (::IsWindowVisible(window)) {
    if (::IsIconic(window)) {
      ::ShowWindow(window, SW_RESTORE);
    }
    ::SetForegroundWindow(window);
  }
  return false;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  if (!IsOnlyInstance()) {
    return EXIT_SUCCESS;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(kWindowTitle, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
