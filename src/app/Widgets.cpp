#include "app/Widgets.h"
#include "app/Theme.h"
#include "imgui_internal.h"
#include <algorithm>
#include <cmath>
#include <cstdio>

namespace lx {

// One component. `drag` picks DragScalar over SliderScalar; `compact` omits the label (multi-component rows).
static bool Field(const char* label, ImGuiDataType type, void* v, const void* pMin, const void* pMax,
                  float speed, const char* fmt, ImGuiSliderFlags flags, bool drag, float width, bool compact) {
    ImGuiWindow* win = ImGui::GetCurrentWindow();
    if (win->SkipItems) return false;
    ImGuiContext& g = *GImGui;
    const ImGuiStyle& st = ImGui::GetStyle();
    const float scale = st.FontScaleDpi;

    char idbuf[160];
    std::snprintf(idbuf, sizeof idbuf, "##%s", label);
    const ImGuiID id = win->GetID(idbuf);
    const char* labelEnd = ImGui::FindRenderedTextEnd(label);

    ImVec2 p = ImGui::GetCursorScreenPos();
    if (width <= 0) {
        // A labelled row owns its label, so only an explicit SetNextItemWidth narrows it (PushItemWidth is ignored).
        const bool custom = (g.NextItemData.HasFlags & ImGuiNextItemDataFlags_HasWidth) != 0 || compact;
        width = custom ? ImGui::CalcItemWidth() : ImGui::GetContentRegionAvail().x;
    }
    const ImVec2 size(std::max(width, 24.0f), ImGui::GetFrameHeight() + 2.0f * std::floor(3.0f * scale));
    const ImRect bb(p, ImVec2(p.x + size.x, p.y + size.y));

    // Double-click types a value: ImGui already does that for Ctrl+click, so present it as one.
    const bool dbl = ImGui::IsMouseHoveringRect(bb.Min, bb.Max) && ImGui::IsMouseDoubleClicked(0) && !ImGui::IsAnyItemActive();
    if (dbl) g.IO.KeyCtrl = true;

    const bool typing = ImGui::TempInputIsActive(id);
    if (!typing) {   // ImGui still does the interaction; its own frame, grab and text are hidden and redrawn below
        const ImVec4 none(0, 0, 0, 0);
        ImGui::PushStyleColor(ImGuiCol_FrameBg, none);       ImGui::PushStyleColor(ImGuiCol_FrameBgHovered, none);
        ImGui::PushStyleColor(ImGuiCol_FrameBgActive, none); ImGui::PushStyleColor(ImGuiCol_SliderGrab, none);
        ImGui::PushStyleColor(ImGuiCol_SliderGrabActive, none); ImGui::PushStyleColor(ImGuiCol_Text, none);
    }
    ImGui::SetNextItemWidth(size.x);
    ImGui::PushStyleVarY(ImGuiStyleVar_FramePadding, st.FramePadding.y + std::floor(3.0f * scale));   // makes ImGui's hit box and layout as tall as the row
    const bool changed = drag ? ImGui::DragScalar(idbuf, type, v, speed, pMin, pMax, fmt, flags)
                              : ImGui::SliderScalar(idbuf, type, v, pMin, pMax, fmt, flags);
    ImGui::PopStyleVar();
    if (!typing) ImGui::PopStyleColor(6);
    if (dbl) g.IO.KeyCtrl = false;
    if (typing || ImGui::TempInputIsActive(id)) return changed;

    const bool hot = ImGui::IsItemHovered(), held = ImGui::IsItemActive();
    ImDrawList* dl = win->DrawList;
    const ImU32 hair = IM_COL32(255, 255, 255, 36);
    dl->AddRectFilled(bb.Min, bb.Max, hot || held ? IM_COL32(255, 255, 255, held ? 20 : 12) : IM_COL32(255, 255, 255, 6));

    // Value text, right aligned (centred when there is no label to share the row with).
    char val[64];
    ImGui::DataTypeFormatString(val, sizeof val, type, v, fmt);
    const ImVec2 vs = ImGui::CalcTextSize(val);
    const float pad = st.FramePadding.x;
    const float ty = bb.Min.y + st.FramePadding.y - 1.0f * scale;
    const ImU32 valCol = ImGui::GetColorU32(held ? kAccent : kTextPrimary);
    if (compact || labelEnd == label) dl->AddText(ImVec2(bb.Min.x + (size.x - vs.x) * 0.5f, ty), valCol, val);
    else {
        dl->AddText(ImVec2(bb.Max.x - pad - vs.x, ty), valCol, val);
        dl->PushClipRect(bb.Min, ImVec2(bb.Max.x - pad * 2 - vs.x, bb.Max.y), true);
        dl->AddText(ImVec2(bb.Min.x + pad, ty), ImGui::GetColorU32(hot ? kTextPrimary : kTextSecondary), label, labelEnd);
        dl->PopClipRect();
    }

    // Track: 2px rule along the bottom, end ticks, filled segment and a square notch.
    const float th = std::max(2.0f, std::floor(2.0f * scale));
    const float ty1 = bb.Max.y - 3.0f * scale, ty0 = ty1 - th;
    const float x0 = bb.Min.x + pad, x1 = bb.Max.x - pad;
    const float tk = 4.0f * scale;
    dl->AddRectFilled(ImVec2(x0, ty0), ImVec2(x1, ty1), hair);
    dl->AddLine(ImVec2(x0 + 0.5f, ty0 - tk), ImVec2(x0 + 0.5f, ty1), IM_COL32(255, 255, 255, 60));
    dl->AddLine(ImVec2(x1 - 0.5f, ty0 - tk), ImVec2(x1 - 0.5f, ty1), IM_COL32(255, 255, 255, 60));
    if (pMin && pMax) {
        double a, b, cur;
        if (type == ImGuiDataType_Float) { a = *(const float*)pMin; b = *(const float*)pMax; cur = *(float*)v; }
        else { a = *(const int*)pMin; b = *(const int*)pMax; cur = *(int*)v; }
        if (b > a) {
            double r = (cur - a) / (b - a);
            if ((flags & ImGuiSliderFlags_Logarithmic) && a > 0.0 && cur > 0.0) r = std::log(cur / a) / std::log(b / a);
            r = std::clamp(r, 0.0, 1.0);
            const float gx = std::floor(x0 + (float)r * (x1 - x0));
            const ImU32 acc = AccentU32(held ? 255 : 220);
            dl->AddRectFilled(ImVec2(x0, ty0), ImVec2(gx, ty1), acc);
            const float gw = 2.0f * scale + 1.0f, gh = 4.0f * scale;
            dl->AddRectFilled(ImVec2(gx - gw, ty0 - gh), ImVec2(gx + gw, ty1 + 1.0f * scale), acc);
        }
    } else if (hot || held) {
        dl->AddRectFilled(ImVec2(x0, ty0), ImVec2(x1, ty1), AccentU32(held ? 200 : 90));   // unbounded drag: no fill, just feedback
    }
    return changed;
}

template <typename T>
static bool Multi(const char* label, ImGuiDataType type, T* v, int n, const T* pMin, const T* pMax, float speed,
                  const char* fmt, ImGuiSliderFlags flags, bool drag) {
    ImGuiWindow* win = ImGui::GetCurrentWindow();
    if (win->SkipItems) return false;
    const ImGuiStyle& st = ImGui::GetStyle();
    const char* labelEnd = ImGui::FindRenderedTextEnd(label);
    const bool hasLabel = labelEnd != label;
    float total = ImGui::GetContentRegionAvail().x;
    if (hasLabel) total = std::max(total * 0.72f, 60.0f * n);
    const float w = std::floor((total - st.ItemInnerSpacing.x * (n - 1)) / n);
    bool changed = false;
    ImGui::PushID(label);
    for (int i = 0; i < n; ++i) {
        if (i) ImGui::SameLine(0, st.ItemInnerSpacing.x);
        char id[8]; std::snprintf(id, sizeof id, "%c", "XYZW"[i]);
        ImGui::PushID(i);
        changed |= Field(id, type, &v[i], pMin, pMax, speed, fmt, flags, drag, w, true);
        ImGui::PopID();
    }
    ImGui::PopID();
    if (hasLabel) { ImGui::SameLine(0, st.ItemInnerSpacing.x); ImGui::TextUnformatted(label, labelEnd); }
    return changed;
}

bool SliderFloat(const char* l, float* v, float lo, float hi, const char* f, ImGuiSliderFlags fl) {
    return Field(l, ImGuiDataType_Float, v, &lo, &hi, 0, f, fl, false, 0, false);
}
bool SliderInt(const char* l, int* v, int lo, int hi, const char* f, ImGuiSliderFlags fl) {
    return Field(l, ImGuiDataType_S32, v, &lo, &hi, 0, f, fl, false, 0, false);
}
bool DragFloat(const char* l, float* v, float s, float lo, float hi, const char* f, ImGuiSliderFlags fl) {
    const bool ranged = lo < hi;
    return Field(l, ImGuiDataType_Float, v, ranged ? &lo : nullptr, ranged ? &hi : nullptr, s, f, fl, true, 0, false);
}
bool DragInt(const char* l, int* v, float s, int lo, int hi, const char* f, ImGuiSliderFlags fl) {
    const bool ranged = lo < hi;
    return Field(l, ImGuiDataType_S32, v, ranged ? &lo : nullptr, ranged ? &hi : nullptr, s, f, fl, true, 0, false);
}
bool SliderFloat2(const char* l, float* v, float lo, float hi, const char* f, ImGuiSliderFlags fl) { return Multi<float>(l, ImGuiDataType_Float, v, 2, &lo, &hi, 0, f, fl, false); }
bool SliderFloat3(const char* l, float* v, float lo, float hi, const char* f, ImGuiSliderFlags fl) { return Multi<float>(l, ImGuiDataType_Float, v, 3, &lo, &hi, 0, f, fl, false); }
bool DragFloat2(const char* l, float* v, float s, float lo, float hi, const char* f, ImGuiSliderFlags fl) {
    const bool r = lo < hi; return Multi<float>(l, ImGuiDataType_Float, v, 2, r ? &lo : nullptr, r ? &hi : nullptr, s, f, fl, true);
}
bool DragFloat3(const char* l, float* v, float s, float lo, float hi, const char* f, ImGuiSliderFlags fl) {
    const bool r = lo < hi; return Multi<float>(l, ImGuiDataType_Float, v, 3, r ? &lo : nullptr, r ? &hi : nullptr, s, f, fl, true);
}

bool Checkbox(const char* label, bool* v) {
    ImGuiWindow* win = ImGui::GetCurrentWindow();
    if (win->SkipItems) return false;
    const ImGuiStyle& st = ImGui::GetStyle();
    const char* end = ImGui::FindRenderedTextEnd(label);
    const ImVec2 ts = ImGui::CalcTextSize(label, end, true);
    const float box = std::floor(ImGui::GetFontSize() * 0.86f);
    const ImVec2 p = ImGui::GetCursorScreenPos();
    const float h = ImGui::GetFrameHeight();
    const float w = box + (ts.x > 0 ? st.ItemInnerSpacing.x + ts.x : 0.0f);
    const bool pressed = ImGui::InvisibleButton(label, ImVec2(w, h));
    if (pressed) *v = !*v;
    const bool hot = ImGui::IsItemHovered();
    ImDrawList* dl = win->DrawList;
    const ImVec2 a(p.x, std::floor(p.y + (h - box) * 0.5f)), b(a.x + box, a.y + box);
    dl->AddRectFilled(a, b, IM_COL32(255, 255, 255, hot ? 18 : 8));
    dl->AddRect(a, b, *v ? AccentU32(200) : IM_COL32(255, 255, 255, hot ? 90 : 56));
    if (*v) { const float in = std::max(3.0f, std::floor(box * 0.28f)); dl->AddRectFilled(ImVec2(a.x + in, a.y + in), ImVec2(b.x - in, b.y - in), AccentU32(255)); }
    if (ts.x > 0) dl->AddText(ImVec2(b.x + st.ItemInnerSpacing.x, p.y + (h - ts.y) * 0.5f), ImGui::GetColorU32(hot ? kTextPrimary : kTextSecondary), label, end);
    return pressed;
}

}  // namespace lx
