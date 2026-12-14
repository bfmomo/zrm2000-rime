#pragma once

#include "resource.h"
#include <resource.h>
#include <WeaselIPC.h>
#include <WeaselUI.h>
#include <RimeWithWeasel.h>
#include <WeaselUtility.h>
#include <filesystem>
#include <functional>
#include <memory>
#include <thread>
#include <string>
#include <vector>
#include <algorithm>
#include <cwctype>
#include <ctime>
#include <fstream>
#include <cstdlib>
#include <winhttp.h>
#pragma comment(lib, "winhttp.lib")

#include "WeaselTrayIcon.h"

namespace fs = std::filesystem;

// 自然码2000 定制：移除 WinSparkle 自动更新，手动"检查更新"改为比对永硕空间版本标识。
#define ZRM_VERSION L"1.2.20"

class WeaselServerApp {
 public:
  static bool execute(const fs::path& cmd, const std::wstring& args) {
    // 只有静默部署 /deploy 才隐藏窗口；输入法设定、用户词典管理（/dict）等必须显示
    const bool silent = cmd.filename().wstring() == L"WeaselDeployer.exe" &&
                        args == L"/deploy";
    const int show = silent ? SW_HIDE : SW_SHOWNORMAL;
    return (uintptr_t)ShellExecuteW(NULL, NULL, cmd.c_str(), args.c_str(), NULL,
                                    show) > 32;
  }

  static bool explore(const fs::path& path) {
    std::wstring quoted_path(L"\"" + path.wstring() + L"\"");
    return (uintptr_t)ShellExecuteW(NULL, L"explore", quoted_path.c_str(), NULL,
                                    NULL, SW_SHOWNORMAL) > 32;
  }

  static bool open(const fs::path& path) {
    return (uintptr_t)ShellExecuteW(NULL, L"open", path.c_str(), NULL, NULL,
                                    SW_SHOWNORMAL) > 32;
  }

  // 自然码2000：帮助文档优先打开随程序安装的 zrm2000-help.html
  static bool open_help() {
    std::error_code ec;
    fs::path local = install_dir() / L"zrm2000-help.html";
    if (fs::exists(local, ec))
      return open(local);
    fs::path user = WeaselUserDataPath() / L"zrm2000-help.html";
    if (fs::exists(user, ec))
      return open(user);
    return (uintptr_t)ShellExecuteW(
               NULL, L"open", L"https://gitee.com/shenzewen-ts/zrm2000-rime",
               NULL, NULL, SW_SHOWNORMAL) > 32;
  }

  // ---- 自然码2000 手动检查更新：WinHTTP 拉取版本标识并比对 ----
  static std::string HttpGet(const std::wstring& url,
                             DWORD recv_timeout_ms = 10000) {
    std::string result;
    URL_COMPONENTS uc = {};
    uc.dwStructSize = sizeof(uc);
    wchar_t host[256] = {};
    wchar_t urlpath[1024] = {};
    uc.lpszHostName = host;
    uc.dwHostNameLength = _countof(host);
    uc.lpszUrlPath = urlpath;
    uc.dwUrlPathLength = _countof(urlpath);
    if (!WinHttpCrackUrl(url.c_str(), static_cast<DWORD>(url.size()), 0, &uc))
      return result;
    bool secure = (uc.nScheme == INTERNET_SCHEME_HTTPS);
    HINTERNET hs = WinHttpOpen(L"zrm2000-update/1.0",
                               WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, NULL, NULL, 0);
    if (!hs)
      return result;
    // 严格超时：网络异常时最多阻塞 10 秒（线程内），不会拖死消息循环
    WinHttpSetTimeouts(hs, 3000, 3000, 5000, recv_timeout_ms);
    HINTERNET hc = WinHttpConnect(hs, host, uc.nPort, 0);
    if (hc) {
      HINTERNET hr = WinHttpOpenRequest(hc, L"GET", urlpath, NULL,
                                        WINHTTP_NO_REFERER,
                                        WINHTTP_DEFAULT_ACCEPT_TYPES,
                                        secure ? WINHTTP_FLAG_SECURE : 0);
      if (hr) {
        // Gitee raw 会 302 跳到签名 CDN，必须允许 WinHTTP 跟随跳转
        DWORD redirect_policy = WINHTTP_OPTION_REDIRECT_POLICY_ALWAYS;
        WinHttpSetOption(hr, WINHTTP_OPTION_REDIRECT_POLICY, &redirect_policy,
                         sizeof(redirect_policy));
        if (WinHttpSendRequest(hr, NULL, 0, NULL, 0, 0, 0) &&
            WinHttpReceiveResponse(hr, NULL)) {
          DWORD size = 0, downloaded = 0;
          do {
            size = 0;
            if (WinHttpQueryDataAvailable(hr, &size) && size > 0) {
              std::vector<char> buf(size);
              if (WinHttpReadData(hr, buf.data(), size, &downloaded))
                result.append(buf.data(), downloaded);
            }
          } while (size > 0);
        }
        WinHttpCloseHandle(hr);
      }
      WinHttpCloseHandle(hc);
    }
    WinHttpCloseHandle(hs);
    return result;
  }

  static std::vector<int> ParseVersion(const std::wstring& s) {
    std::vector<int> v;
    std::wstring cur;
    size_t i = 0;
    // 跳过前缀（tag 的 "v"、空白等）
    while (i < s.size() &&
           (s[i] == L'v' || s[i] == L'V' || std::iswspace(s[i])))
      i++;
    for (; i < s.size(); i++) {
      wchar_t c = s[i];
      if (c >= L'0' && c <= L'9')
        cur += c;
      else if (c == L'.') {
        if (!cur.empty()) {
          v.push_back(_wtoi(cur.c_str()));
          cur.clear();
        }
      } else
        break;
    }
    if (!cur.empty())
      v.push_back(_wtoi(cur.c_str()));
    return v;
  }

  static bool IsNewer(const std::vector<int>& remote,
                      const std::vector<int>& local) {
    size_t n = remote.size() > local.size() ? remote.size() : local.size();
    for (size_t i = 0; i < n; i++) {
      int r = i < remote.size() ? remote[i] : 0;
      int l = i < local.size() ? local[i] : 0;
      if (r > l)
        return true;
      if (r < l)
        return false;
    }
    return false;
  }

  static bool check_update() {
    // 放到后台线程执行，绝不阻塞 WeaselServer 的消息循环
    // （否则 TSF 连不上服务，会把 AutoCAD/资源管理器等一切正在打字的程序卡死）
    std::thread([]() { _check_update_now(false); }).detach();
    return true;
  }

  // 托盘菜单「每天自动检查更新」开关：切换 HKCU\Software\Rime\Weasel\AutoUpdate
  static bool toggle_auto_update() {
    bool enable = !ZrmAutoUpdateEnabled();
    ZrmSetAutoUpdateEnabled(enable);
    if (enable) {
      _zrm_set_reg_string(L"LastAutoUpdateCheck", L"0");
    }
    return true;
  }

  // 每天自动检查一次更新：只在服务端启动时检查一次（24 小时内不重复联网）
  static void start_auto_update_monitor() {
    std::thread([]() { _auto_update_tick(); }).detach();
  }

  static void _auto_update_tick() {
    if (!ZrmAutoUpdateEnabled())
      return;
    time_t now = ::time(nullptr);
    std::wstring last;
    long long last_check = 0;
    if (RegGetStringValue(HKEY_CURRENT_USER, L"Software\\Rime\\Weasel",
                          L"LastAutoUpdateCheck", last) == ERROR_SUCCESS &&
        !last.empty())
      last_check = _wtoi64(last.c_str());
    if (last_check > 0 && (now - (time_t)last_check) < 24 * 3600)
      return;
    // 先记时间：网络异常时也等 24 小时再试，避免每分钟都去连服务器
    _zrm_set_reg_string(L"LastAutoUpdateCheck",
                        std::to_wstring((long long)now));
    _check_update_now(true);
  }

  static void _zrm_set_reg_string(const wchar_t* name,
                                  const std::wstring& value) {
    HKEY hKey = NULL;
    if (RegCreateKeyExW(HKEY_CURRENT_USER, L"Software\\Rime\\Weasel", 0, NULL,
                        0, KEY_SET_VALUE, NULL, &hKey, NULL) == ERROR_SUCCESS) {
      RegSetValueExW(hKey, name, 0, REG_SZ, (const BYTE*)value.c_str(),
                     (DWORD)((value.size() + 1) * sizeof(wchar_t)));
      RegCloseKey(hKey);
    }
  }

  // 自动升级：从 Gitee 发布页下载对应版本的 setup.exe，静默安装（需管理员）
  static void _auto_upgrade(const std::wstring& tag) {
    std::wstring ver = tag;
    if (!ver.empty() && (ver[0] == L'v' || ver[0] == L'V'))
      ver.erase(ver.begin());
    std::wstring releases =
        L"https://gitee.com/shenzewen-ts/zrm2000-rime/releases";
    std::wstring configured;
    if (RegGetStringValue(HKEY_CURRENT_USER, L"Software\\Rime\\Weasel",
                          L"UpdateDownloadUrl", configured) == ERROR_SUCCESS &&
        !configured.empty())
      releases = configured;
    while (!releases.empty() && releases.back() == L'/')
      releases.pop_back();
    std::wstring url = releases + L"/download/" + tag + L"/zrm2000-rime-" +
                       ver + L"-setup.exe";
    wchar_t tmp[MAX_PATH] = {0};
    GetTempPathW(MAX_PATH, tmp);
    std::wstring file =
        std::wstring(tmp) + L"zrm2000-rime-" + ver + L"-setup.exe";
    std::string data = HttpGet(url, 60000);
    bool downloaded = false;
    if (!data.empty()) {
      std::ofstream out(fs::path(file), std::ios::binary | std::ios::trunc);
      if (out) {
        out.write(data.data(), (std::streamsize)data.size());
        out.close();
        downloaded = out.good();
      }
    }
    if (!downloaded) {
      std::wstring msg = L"自动升级失败：无法从 Gitee 下载安装包。\n" + url +
                         L"\n\n是否打开下载页面手动下载？";
      if (MessageBoxW(NULL, msg.c_str(), L"自然码2000 自动升级",
                      MB_YESNO | MB_ICONWARNING) == IDYES)
        ShellExecuteW(NULL, L"open", releases.c_str(), NULL, NULL,
                      SW_SHOWNORMAL);
      return;
    }
    HINSTANCE h = ShellExecuteW(NULL, L"runas", file.c_str(), L"/S", NULL,
                                SW_SHOWNORMAL);
    if ((INT_PTR)h <= 32) {
      MessageBoxW(NULL,
                  L"自动升级：无法启动安装程序（可能取消了管理员授权）。",
                  L"自然码2000 自动升级", MB_OK | MB_ICONWARNING);
    }
  }

  static bool _check_update_now(bool autoCheck) {
    std::wstring ver_url;
    // zrm2000: 没有该值时用内置默认地址（全新安装不会弹“未配置”）；显式清空才算关闭。
    LSTATUS vst = RegGetStringValue(HKEY_CURRENT_USER, L"Software\\Rime\\Weasel",
                                    L"UpdateVersionUrl", ver_url);
    if (vst == ERROR_FILE_NOT_FOUND) {
      ver_url = L"https://gitee.com/api/v5/repos/shenzewen-ts/zrm2000-rime/tags";
    } else if (vst != ERROR_SUCCESS || ver_url.empty()) {
      if (!autoCheck)
        MessageBoxW(NULL, L"检查更新已关闭（注册表 UpdateVersionUrl 为空）",
                    L"自然码2000 检查更新", MB_OK | MB_ICONINFORMATION);
      return false;
    }

    std::string body = HttpGet(ver_url);
    if (body.empty()) {
      if (!autoCheck)
        MessageBoxW(NULL, L"检查更新失败：无法访问更新地址。",
                    L"自然码2000 检查更新", MB_OK | MB_ICONWARNING);
      return false;
    }

    std::wstring body_w(body.begin(), body.end());
    std::wstring remote_str;
    std::vector<int> remote;
    if (body_w.find(L"\"name\":\"") != std::wstring::npos) {
      // Gitee tags API JSON：[{"name":"v1.2.0",...},...] —— 取最大版本号
      const std::wstring key = L"\"name\":\"";
      size_t pos = 0;
      std::vector<int> best;
      while ((pos = body_w.find(key, pos)) != std::wstring::npos) {
        pos += key.size();
        size_t e = body_w.find(L'"', pos);
        if (e == std::wstring::npos)
          break;
        std::wstring tag = body_w.substr(pos, e - pos);
        auto v = ParseVersion(tag);
        if (!v.empty() && IsNewer(v, best)) {
          best = v;
          remote_str = tag;
        }
        pos = e;
      }
      remote = best;
    } else {
      remote_str = body_w;
      while (!remote_str.empty() && std::iswspace(remote_str.front()))
        remote_str.erase(remote_str.begin());
      while (!remote_str.empty() && std::iswspace(remote_str.back()))
        remote_str.pop_back();
      remote = ParseVersion(remote_str);
    }
    auto local = ParseVersion(ZRM_VERSION);
    if (remote.empty()) {
      if (!autoCheck)
        MessageBoxW(NULL, L"更新地址返回的内容不是版本号。",
                    L"自然码2000 检查更新", MB_OK | MB_ICONWARNING);
      return false;
    }

    if (IsNewer(remote, local)) {
      std::wstring msg = L"发现新版本 " + remote_str +
                         L"，是否立即自动升级？\n（将从 Gitee 下载安装包并安装）";
      int r = MessageBoxW(NULL, msg.c_str(), L"自然码2000 检查更新",
                          MB_YESNO | MB_ICONQUESTION);
      if (r == IDYES)
        _auto_upgrade(remote_str);
    } else if (!autoCheck) {
      MessageBoxW(NULL, L"已是最新版本。", L"自然码2000 检查更新",
                  MB_OK | MB_ICONINFORMATION);
    }
    return true;
  }

  static fs::path install_dir() {
    WCHAR exe_path[MAX_PATH] = {0};
    GetModuleFileNameW(GetModuleHandle(NULL), exe_path, _countof(exe_path));
    return fs::path(exe_path).remove_filename();
  }

 public:
  WeaselServerApp();
  ~WeaselServerApp();
  int Run();

 protected:
  void SetupMenuHandlers();

  weasel::Server m_server;
  weasel::UI m_ui;
  WeaselTrayIcon tray_icon;
  std::unique_ptr<RimeWithWeaselHandler> m_handler;
};
