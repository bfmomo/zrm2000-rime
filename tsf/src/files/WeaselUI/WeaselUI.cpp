#include "WeaselPanel.h"
#include <WeaselUI.h>

namespace weasel {
// ----------------------------------------------------------------------------
class UIImpl {
 public:
  WeaselPanel panel;
  UIImpl(UI& ui) : panel(ui) {}
  ~UIImpl() {}
  bool IsShown() const {
    return panel.IsWindow() && ::IsWindowVisible(panel.hwnd());
  }
  void Refresh() {
    if (!panel.IsWindow())
      return;
    panel.Refresh();
  }
  void RepositionPreview() {
    if (panel.IsWindow())
      panel.RepositionPreview();
  }
  void Show() {
    if (!panel.IsWindow())
      return;
    panel.ShowWindow(SW_SHOWNA);
  }
  void Hide() {
    if (!panel.IsWindow())
      return;
    panel.ShowWindow(SW_HIDE);
  }
  void ShowWithTimeout(size_t millisec) { panel.ShowWithTimeout(millisec); }
  bool IsCountingDown() const { return panel.IsCountingDown(); }
};
// ----------------------------------------------------------------------------
BOOL UI::IsCountingDown() const {
  return pimpl_ && pimpl_->panel.IsCountingDown();
};

UI::UI() : pimpl_(nullptr), in_server_(false) {}

UI::~UI() {
  if (pimpl_)
    Destroy(true);
}
BOOL UI::IsShown() const {
  return pimpl_ && pimpl_->IsShown();
}
void UI::UpdateInputPosition(RECT const& rc) {
  if (pimpl_ && pimpl_->panel.IsWindow()) {
    pimpl_->panel.MoveTo(rc);
  }
}
namespace {
// 原自然码式双层提示行（2026-12-20）：
//   上行 = 已确认的缓冲文字 + 当前高亮候选预览 + 光标下划线
//   下行 = 当前编码 + 候选（编码写到首个候选的 label 前）
// Rime 的 preedit 中，HIGHLIGHTED 范围之前是已确认的缓冲，之后是活动编码；
// 光标在中间（切码修改中）时不动 preedit，保留 Rime 原样显示。
void ApplyZrmBufferDisplay(Context& ctx) {
  std::wstring raw = ctx.preedit.str;

  std::wstring t = raw;
  while (!t.empty() && t.back() == L' ')
    t.pop_back();
  if (t.empty())
    return;
  // Rime 的 soft_cursor 会把 U+2038 (‸) 插在光标处。只有光标在末尾（正常预览）才
  // 改成缓冲行；光标在中间（切码修改中）时保留 Rime 原样显示。
  size_t caret_at = t.find(L'\u2038');
  bool caret_mid = false;
  if (caret_at != std::wstring::npos) {
    if (caret_at + 1 != t.size())
      caret_mid = true;
    t.erase(caret_at, 1);
  }
  int sel_start = -1;
  for (const auto& attr : ctx.preedit.attributes) {
    if (attr.type == HIGHLIGHTED) {
      sel_start = attr.range.start;
      break;
    }
  }
  int split = static_cast<int>(t.size());
  if (sel_start >= 0 && sel_start <= split)
    split = sel_start;
  else {
    while (split > 0) {
      wchar_t c = t[split - 1];
      if ((c >= L'a' && c <= L'z') || (c >= L'A' && c <= L'Z') ||
          (c >= L'0' && c <= L'9') || c == L'/' || c == L'\'')
        --split;
      else
        break;
    }
  }
  std::wstring prefix = t.substr(0, split);
  std::wstring code = t.substr(split);
  int hi = ctx.cinfo.highlighted;
  if (hi < 0 || hi >= static_cast<int>(ctx.cinfo.candies.size()))
    hi = 0;
  if (ctx.cinfo.candies.empty()) {
    // 无候选（比如英文词）：上行留空（只剩光标），下行照常显示编码。
    // 占位的空候选只存在于客户端 UI 副本，不影响 server 的候选与回车原样上屏。
    ctx.cinfo.candies.push_back(Text(L""));
    ctx.cinfo.comments.push_back(Text(L""));
    ctx.cinfo.labels.push_back(Text(L""));
    ctx.cinfo.highlighted = 0;
  }
  std::wstring preview = prefix;
  if (!ctx.cinfo.candies.empty())
    preview += ctx.cinfo.candies[hi].str;
  preview += L"_";
  ctx.preedit.str = preview;
  ctx.preedit.attributes.clear();
  if (!code.empty() && !ctx.cinfo.labels.empty()) {
    std::wstring code_disp = code;
    if (caret_mid) {
      size_t rel = caret_at >= (size_t)split ? caret_at - (size_t)split : 0;
      if (rel <= code_disp.size())
        code_disp.insert(rel, 1, L'\u2038');
    }
    ctx.cinfo.labels[0].str = code_disp + L"\x2502" + ctx.cinfo.labels[0].str;
  }
}
}  // namespace
void UI::Update(const Context& ctx, const Status& status) {
  if (ctx_ == ctx && status_ == status)
    return;
  ctx_ = ctx;
  status_ = status;
  if (style_.candidate_abbreviate_length > 0) {
    for (auto& c : ctx_.cinfo.candies) {
      if (c.str.length() > (size_t)style_.candidate_abbreviate_length) {
        c.str =
            c.str.substr(0, (size_t)style_.candidate_abbreviate_length - 1) +
            L"..." + c.str.substr(c.str.length() - 1);
      }
    }
  }
  ApplyZrmBufferDisplay(ctx_);
  Refresh();
}
void UI::Refresh() {
  if (pimpl_) {
    pimpl_->Refresh();
  }
}
void UI::RepositionPreview() {
  if (pimpl_)
    pimpl_->RepositionPreview();
}
void UI::ShowWithTimeout(size_t millisec) {
  if (pimpl_) {
    pimpl_->ShowWithTimeout(millisec);
  }
}
void UI::Show() {
  if (pimpl_) {
    pimpl_->Show();
  }
}
void UI::Hide() {
  if (pimpl_) {
    pimpl_->Hide();
  }
}
void UI::Destroy(bool full) {
  if (pimpl_) {
    if (pimpl_->panel.IsWindow())
      pimpl_->panel.DestroyWindow();
    if (full) {
      // ensure window resources and shared devices are released
      pimpl_->panel.ReleaseAllResources();
      pimpl_.reset();
    }
  }
}
bool UI::Create(HWND parent, bool preview_mode) {
  if (pimpl_) {
    pimpl_->panel.SetPreviewMode(preview_mode);
    pimpl_->panel.Create(parent, preview_mode);
    return true;
  }
  pimpl_ = std::make_unique<UIImpl>(*this);
  if (!pimpl_)
    return false;
  return pimpl_->panel.Create(parent, preview_mode);
}
bool UI::GetIsReposition() {
  return pimpl_ && pimpl_->panel.GetIsReposition();
}

HWND UI::hwnd() {
  if (pimpl_ && pimpl_->panel.IsWindow())
    return pimpl_->panel.hwnd();
  return nullptr;
}
}  // namespace weasel
