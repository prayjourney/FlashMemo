#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <string>

#include "flutter_window.h"
#include "utils.h"

/// 应用窗口标题按系统显示语言切换:
/// 简中「闪卡单词」/ 繁中「閃卡單字」/ 其他语言「Flash Memo」
static std::wstring GetWindowTitleForSystemLocale() {
  wchar_t name[LOCALE_NAME_MAX_LENGTH] = {};
  if (!::GetUserDefaultLocaleName(name, LOCALE_NAME_MAX_LENGTH)) {
    return L"Flash Memo";
  }
  const std::wstring locale(name);
  if (locale.rfind(L"zh", 0) != 0) {
    return L"Flash Memo";
  }
  const bool is_traditional = locale.find(L"hant") != std::wstring::npos ||
                              locale.find(L"Hant") != std::wstring::npos ||
                              locale.find(L"TW") != std::wstring::npos ||
                              locale.find(L"HK") != std::wstring::npos ||
                              locale.find(L"MO") != std::wstring::npos;
  return is_traditional ? L"閃卡單字" : L"闪卡单词";
}

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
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
  // 初始尺寸 420 x 780（竖屏比例，类似手机尺寸）
  Win32Window::Size size(420, 780);
  if (!window.Create(GetWindowTitleForSystemLocale().c_str(), origin, size)) {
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
