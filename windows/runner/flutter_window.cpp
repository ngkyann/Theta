#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <algorithm>
#include <cctype>
#include <filesystem>
#include <map>
#include <optional>
#include <set>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"

namespace {

std::string WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) {
    return "";
  }
  const int size_needed = WideCharToMultiByte(
      CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()), nullptr, 0,
      nullptr, nullptr);
  if (size_needed <= 0) {
    return "";
  }
  std::string result(static_cast<size_t>(size_needed), '\0');
  WideCharToMultiByte(CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()),
                      result.data(), size_needed, nullptr, nullptr);
  return result;
}

std::string ToLowerAscii(std::string text) {
  std::transform(text.begin(), text.end(), text.begin(),
                 [](unsigned char ch) { return static_cast<char>(std::tolower(ch)); });
  return text;
}

std::string FriendlyAppNameFromExe(const std::string& exe_name) {
  std::string stem = exe_name;
  const size_t dot = stem.find_last_of('.');
  if (dot != std::string::npos) {
    stem = stem.substr(0, dot);
  }
  if (stem.empty()) {
    return exe_name;
  }
  const std::string lower = ToLowerAscii(stem);
  if (lower == "chrome") return "Google Chrome";
  if (lower == "msedge") return "Microsoft Edge";
  if (lower == "firefox") return "Mozilla Firefox";
  if (lower == "discord") return "Discord";
  if (lower == "spotify") return "Spotify";
  if (lower == "steam") return "Steam";
  if (lower == "telegram") return "Telegram";
  if (lower == "code") return "Visual Studio Code";
  if (lower == "vlc") return "VLC Media Player";
  if (lower == "obs64") return "OBS Studio";
  stem[0] = static_cast<char>(std::toupper(static_cast<unsigned char>(stem[0])));
  return stem;
}

std::optional<std::string> QueryProcessExeName(DWORD pid) {
  if (pid == 0) {
    return std::nullopt;
  }
  HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!process) {
    return std::nullopt;
  }
  wchar_t buffer[MAX_PATH * 2];
  DWORD size = static_cast<DWORD>(std::size(buffer));
  const BOOL ok = QueryFullProcessImageNameW(process, 0, buffer, &size);
  CloseHandle(process);
  if (!ok || size == 0) {
    return std::nullopt;
  }
  const std::filesystem::path exe_path(std::wstring(buffer, size));
  return WideToUtf8(exe_path.filename().wstring());
}

struct WindowEnumContext {
  std::map<std::string, std::string>* apps_by_exe;
  DWORD self_pid;
};

BOOL CALLBACK CollectWindowAppProc(HWND hwnd, LPARAM lparam) {
  if (!IsWindowVisible(hwnd)) {
    return TRUE;
  }
  const int title_len = GetWindowTextLengthW(hwnd);
  if (title_len <= 0) {
    return TRUE;
  }
  DWORD pid = 0;
  GetWindowThreadProcessId(hwnd, &pid);
  auto* ctx = reinterpret_cast<WindowEnumContext*>(lparam);
  if (pid == 0 || pid == ctx->self_pid) {
    return TRUE;
  }
  const auto exe_opt = QueryProcessExeName(pid);
  if (!exe_opt.has_value() || exe_opt->empty()) {
    return TRUE;
  }
  const std::string lower_exe = ToLowerAscii(*exe_opt);
  if (lower_exe == "theta.exe" || lower_exe == "applicationframehost.exe" ||
      lower_exe == "textinputhost.exe" || lower_exe == "shellexperiencehost.exe") {
    return TRUE;
  }
  if (ctx->apps_by_exe->find(lower_exe) == ctx->apps_by_exe->end()) {
    (*ctx->apps_by_exe)[lower_exe] = FriendlyAppNameFromExe(*exe_opt);
  }
  return TRUE;
}

void CollectAppPathsFromHive(HKEY root_hive,
                             std::map<std::string, std::string>* apps_by_exe) {
  HKEY app_paths_key = nullptr;
  const wchar_t* subkey =
      L"SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\App Paths";
  if (RegOpenKeyExW(root_hive, subkey, 0, KEY_READ, &app_paths_key) !=
      ERROR_SUCCESS) {
    return;
  }
  DWORD index = 0;
  wchar_t name_buf[260];
  while (true) {
    DWORD name_len = static_cast<DWORD>(std::size(name_buf));
    const LONG status = RegEnumKeyExW(app_paths_key, index++, name_buf,
                                      &name_len, nullptr, nullptr, nullptr,
                                      nullptr);
    if (status == ERROR_NO_MORE_ITEMS) {
      break;
    }
    if (status == ERROR_SUCCESS && name_len > 0) {
      const std::string exe_name = WideToUtf8(std::wstring(name_buf, name_len));
      const std::string lower_exe = ToLowerAscii(exe_name);
      if (lower_exe.size() > 4 &&
          lower_exe.substr(lower_exe.size() - 4) == ".exe" &&
          lower_exe != "theta.exe" &&
          apps_by_exe->find(lower_exe) == apps_by_exe->end()) {
        (*apps_by_exe)[lower_exe] = FriendlyAppNameFromExe(exe_name);
      }
    }
  }
  RegCloseKey(app_paths_key);
}

flutter::EncodableList LoadWindowsApps() {
  std::map<std::string, std::string> apps_by_exe;
  WindowEnumContext ctx{&apps_by_exe, GetCurrentProcessId()};
  EnumWindows(CollectWindowAppProc, reinterpret_cast<LPARAM>(&ctx));
  CollectAppPathsFromHive(HKEY_LOCAL_MACHINE, &apps_by_exe);
  CollectAppPathsFromHive(HKEY_CURRENT_USER, &apps_by_exe);

  flutter::EncodableList list;
  for (const auto& [exe, name] : apps_by_exe) {
    flutter::EncodableMap entry;
    entry[flutter::EncodableValue("name")] = flutter::EncodableValue(name);
    entry[flutter::EncodableValue("packageName")] = flutter::EncodableValue(exe);
    list.push_back(flutter::EncodableValue(entry));
  }
  return list;
}

flutter::EncodableValue GetForegroundAppInfo() {
  HWND hwnd = GetForegroundWindow();
  if (!hwnd) {
    return flutter::EncodableValue();
  }
  DWORD pid = 0;
  GetWindowThreadProcessId(hwnd, &pid);
  if (pid == 0 || pid == GetCurrentProcessId()) {
    return flutter::EncodableValue();
  }
  const auto exe_opt = QueryProcessExeName(pid);
  if (!exe_opt.has_value() || exe_opt->empty()) {
    return flutter::EncodableValue();
  }
  const std::string lower_exe = ToLowerAscii(*exe_opt);
  if (lower_exe == "theta.exe") {
    return flutter::EncodableValue();
  }

  wchar_t title_buf[512];
  const int title_len = GetWindowTextW(hwnd, title_buf,
                                       static_cast<int>(std::size(title_buf)));
  const std::string title =
      title_len > 0 ? WideToUtf8(std::wstring(title_buf, title_len)) : "";

  flutter::EncodableMap info;
  info[flutter::EncodableValue("packageName")] =
      flutter::EncodableValue(lower_exe);
  info[flutter::EncodableValue("name")] =
      flutter::EncodableValue(FriendlyAppNameFromExe(*exe_opt));
  info[flutter::EncodableValue("title")] = flutter::EncodableValue(title);
  return flutter::EncodableValue(info);
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetupThetaMethodChannel();
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::SetupThetaMethodChannel() {
  theta_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "theta/apps",
          &flutter::StandardMethodCodec::GetInstance());

  theta_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) {
        const std::string& method = call.method_name();
        if (method == "getPlatformCapabilities") {
          flutter::EncodableMap caps;
          caps[flutter::EncodableValue("platform")] =
              flutter::EncodableValue("windows");
          caps[flutter::EncodableValue("supportsInstalledApps")] =
              flutter::EncodableValue(true);
          caps[flutter::EncodableValue("supportsForegroundTracking")] =
              flutter::EncodableValue(true);
          caps[flutter::EncodableValue("supportsBackgroundService")] =
              flutter::EncodableValue(false);
          caps[flutter::EncodableValue("supportsLocalNotifications")] =
              flutter::EncodableValue(true);
          result->Success(flutter::EncodableValue(caps));
        } else if (method == "getTimeZone") {
          result->Success(flutter::EncodableValue());
        } else if (method == "hasUsageAccess") {
          result->Success(flutter::EncodableValue(true));
        } else if (method == "getApps") {
          result->Success(flutter::EncodableValue(LoadWindowsApps()));
        } else if (method == "getForegroundApp") {
          result->Success(GetForegroundAppInfo());
        } else if (method == "getDailyUsage") {
          result->Success(flutter::EncodableList());
        } else if (method == "openUsageAccessSettings" ||
                   method == "saveAndStartMonitor" ||
                   method == "stopMonitor") {
          result->Success(flutter::EncodableValue());
        } else {
          result->NotImplemented();
        }
      });
}

void FlutterWindow::OnDestroy() {
  theta_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
