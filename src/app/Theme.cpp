#include "app/Theme.h"
#include "imgui.h"
#include "imgui_internal.h"
#include <cstdio>

static ImVec4 Hex(unsigned rgb, float a = 1.0f) {
    return ImVec4(((rgb >> 16) & 0xFF) / 255.0f, ((rgb >> 8) & 0xFF) / 255.0f, (rgb & 0xFF) / 255.0f, a);
}

void ApplyLeorixTheme(float dpiScale) {
    // Ink-black panels on a slightly lighter title strip, white hairlines for every edge.
    const ImVec4 chrome = Hex(0x08090b), panel = Hex(0x0b0c0e), strip = Hex(0x121418), stripActive = Hex(0x161b20);
    const ImVec4 line = Hex(0xffffff, 0.16f), lineSoft = Hex(0xffffff, 0.08f);
    const ImVec4 field = Hex(0x15181c), fieldHot = Hex(0x1b2025);

    ImGuiStyle& s = ImGui::GetStyle();
    ImGui::StyleColorsDark(&s);
    s.WindowRounding = 0.0f; s.FrameRounding = 0.0f; s.GrabRounding = 0.0f; s.TabRounding = 0.0f;
    s.PopupRounding = 0.0f; s.ScrollbarRounding = 0.0f; s.ChildRounding = 0.0f;
    s.WindowBorderSize = 1.0f; s.FrameBorderSize = 0.0f; s.PopupBorderSize = 1.0f; s.ChildBorderSize = 1.0f;
    s.TabCloseButtonMinWidthSelected = 0.0f; s.TabCloseButtonMinWidthUnselected = 0.0f;
    s.TabBarBorderSize = 1.0f; s.TabBorderSize = 0.0f; s.TabBarOverlineSize = 2.0f; s.TabMinWidthBase = 56.0f;
    s.DockingSeparatorSize = 1.0f; s.SeparatorTextBorderSize = 1.0f;
    s.WindowPadding = ImVec2(10, 8); s.FramePadding = ImVec2(8, 4); s.ItemSpacing = ImVec2(8, 6);
    s.ItemInnerSpacing = ImVec2(6, 4); s.CellPadding = ImVec2(6, 3);
    s.ScrollbarSize = 6.0f; s.GrabMinSize = 4.0f; s.IndentSpacing = 14.0f;
    s.WindowMenuButtonPosition = ImGuiDir_None;
    s.SelectableTextAlign = ImVec2(0.0f, 0.5f);

    ImVec4* c = s.Colors;
    c[ImGuiCol_Text] = kTextPrimary;         c[ImGuiCol_TextDisabled] = kTextMuted;
    c[ImGuiCol_WindowBg] = panel;            c[ImGuiCol_ChildBg] = panel;
    c[ImGuiCol_PopupBg] = Hex(0x0f1114);     c[ImGuiCol_Border] = line;
    c[ImGuiCol_BorderShadow] = Hex(0, 0.0f);
    c[ImGuiCol_FrameBg] = field;             c[ImGuiCol_FrameBgHovered] = fieldHot;
    c[ImGuiCol_FrameBgActive] = Hex(kAccentRGB, 0.14f);
    c[ImGuiCol_TitleBg] = strip;             c[ImGuiCol_TitleBgActive] = stripActive;
    c[ImGuiCol_TitleBgCollapsed] = strip;    c[ImGuiCol_MenuBarBg] = chrome;
    c[ImGuiCol_ScrollbarBg] = Hex(0, 0.0f);  c[ImGuiCol_ScrollbarGrab] = Hex(0xffffff, 0.18f);
    c[ImGuiCol_ScrollbarGrabHovered] = Hex(0xffffff, 0.30f); c[ImGuiCol_ScrollbarGrabActive] = kAccent;
    c[ImGuiCol_CheckMark] = kAccent;         c[ImGuiCol_SliderGrab] = kTextSecondary;
    c[ImGuiCol_SliderGrabActive] = kAccent;
    c[ImGuiCol_Button] = Hex(0x171a1f);      c[ImGuiCol_ButtonHovered] = Hex(0x20252b);
    c[ImGuiCol_ButtonActive] = Hex(0x2a313a);
    c[ImGuiCol_Header] = Hex(kAccentRGB, 0.14f); c[ImGuiCol_HeaderHovered] = Hex(0xffffff, 0.06f);
    c[ImGuiCol_HeaderActive] = Hex(kAccentRGB, 0.24f);
    c[ImGuiCol_Separator] = lineSoft;        c[ImGuiCol_SeparatorHovered] = kAccentDim;
    c[ImGuiCol_SeparatorActive] = kAccent;
    c[ImGuiCol_ResizeGrip] = Hex(0, 0.0f);   c[ImGuiCol_ResizeGripHovered] = kAccentDim;
    c[ImGuiCol_ResizeGripActive] = kAccent;
    // Tabs are flat rectangles on the title strip; the selected one joins the panel below.
    c[ImGuiCol_Tab] = strip;                 c[ImGuiCol_TabHovered] = Hex(0x1c2127);
    c[ImGuiCol_TabSelected] = panel;         c[ImGuiCol_TabSelectedOverline] = kAccent;
    c[ImGuiCol_TabDimmed] = strip;           c[ImGuiCol_TabDimmedSelected] = panel;
    c[ImGuiCol_TabDimmedSelectedOverline] = Hex(0xffffff, 0.30f);
    c[ImGuiCol_DockingPreview] = Hex(kAccentRGB, 0.30f);
    c[ImGuiCol_DockingEmptyBg] = chrome;
    c[ImGuiCol_TableHeaderBg] = strip;       c[ImGuiCol_TableBorderStrong] = line;
    c[ImGuiCol_TableBorderLight] = lineSoft; c[ImGuiCol_TableRowBgAlt] = Hex(0xffffff, 0.02f);
    c[ImGuiCol_TextSelectedBg] = Hex(kAccentRGB, 0.30f);
    c[ImGuiCol_NavCursor] = kAccent;
    c[ImGuiCol_ModalWindowDimBg] = Hex(0x000000, 0.60f);

    s.ScaleAllSizes(dpiScale);
    s.FontScaleDpi = dpiScale;
}

void LoadLeorixFonts(float) {
    ImGuiIO& io = ImGui::GetIO();
    ImGui::GetStyle().FontSizeBase = 14.0f;
    // Bahnschrift (DIN-style, tabular figures) where Windows ships it, then Segoe UI, then ImGui's own font.
    const char* candidates[] = { "C:/Windows/Fonts/bahnschrift.ttf", "C:/Windows/Fonts/segoeui.ttf" };
    for (const char* path : candidates) {
        if (FILE* f = std::fopen(path, "rb")) {
            std::fclose(f);
            if (io.Fonts->AddFontFromFileTTF(path)) return;
        }
    }
    io.Fonts->AddFontDefaultVector();
}

void SectionHeader(const char* label) {
    ImDrawList* dl = ImGui::GetWindowDrawList();
    const float base = ImGui::GetStyle().FontSizeBase * 0.86f;
    ImGui::Dummy(ImVec2(0, 2));
    ImGui::PushFont(nullptr, base);
    ImVec2 p = ImGui::GetCursorScreenPos();
    const float h = ImGui::GetTextLineHeight(), lead = 10.0f * ImGui::GetStyle().FontScaleDpi, gap = 6.0f * ImGui::GetStyle().FontScaleDpi;
    const float right = ImGui::GetWindowPos().x + ImGui::GetWindowContentRegionMax().x;
    ImVec2 ts = ImGui::CalcTextSize(label);
    const float midY = std::floor(p.y + h * 0.5f) + 0.5f;
    const ImU32 rule = ImGui::GetColorU32(ImVec4(1, 1, 1, 0.18f));
    dl->AddLine(ImVec2(p.x, midY), ImVec2(p.x + lead, midY), rule);
    dl->AddText(ImVec2(p.x + lead + gap, p.y), ImGui::GetColorU32(ImGuiCol_Text, 0.62f), label);
    float tail = p.x + lead + gap * 2 + ts.x;
    if (tail < right) dl->AddLine(ImVec2(tail, midY), ImVec2(right, midY), rule);
    ImGui::Dummy(ImVec2(0, h));
    ImGui::PopFont();
    ImGui::Dummy(ImVec2(0, 0));
}

bool FlatToggle(const char* label, bool on, ImVec2 size) {
    const ImGuiStyle& st = ImGui::GetStyle();
    const char* end = ImGui::FindRenderedTextEnd(label);
    ImVec2 ts = ImGui::CalcTextSize(label, end, true);
    if (size.x <= 0) size.x = ts.x + st.FramePadding.x * 2.0f;
    if (size.y <= 0) size.y = ImGui::GetFrameHeight();
    ImVec2 p = ImGui::GetCursorScreenPos();
    bool pressed = ImGui::InvisibleButton(label, size);
    bool hot = ImGui::IsItemHovered(), held = ImGui::IsItemActive();
    ImDrawList* dl = ImGui::GetWindowDrawList();
    ImVec2 q(p.x + size.x, p.y + size.y);
    if (on) dl->AddRectFilled(p, q, AccentU32(40));
    else if (hot || held) dl->AddRectFilled(p, q, IM_COL32(255, 255, 255, held ? 26 : 14));
    dl->AddRect(p, q, on ? AccentU32(90) : IM_COL32(255, 255, 255, 36));
    if (on) dl->AddRectFilled(ImVec2(p.x, q.y - 2), q, AccentU32(255));
    ImU32 tc = on ? AccentU32(255) : ImGui::GetColorU32(hot ? kTextPrimary : kTextSecondary);
    dl->AddText(ImVec2(p.x + (size.x - ts.x) * 0.5f, p.y + (size.y - ts.y) * 0.5f - (on ? 1.0f : 0.0f)), tc, label, end);
    return pressed;
}

bool CollapseHeader(const char* label, ImGuiTreeNodeFlags flags) {
    ImGui::PushStyleColor(ImGuiCol_Header, ImVec4(1, 1, 1, 0.045f));
    ImGui::PushStyleColor(ImGuiCol_HeaderHovered, ImVec4(1, 1, 1, 0.09f));
    ImGui::PushStyleColor(ImGuiCol_HeaderActive, ImVec4(1, 1, 1, 0.12f));
    bool open = ImGui::CollapsingHeader(label, flags);
    ImGui::PopStyleColor(3);
    return open;
}

void HairRule() {
    ImVec2 p = ImGui::GetCursorScreenPos();
    float right = ImGui::GetWindowPos().x + ImGui::GetWindowContentRegionMax().x;
    ImGui::GetWindowDrawList()->AddLine(ImVec2(p.x, std::floor(p.y) + 0.5f), ImVec2(right, std::floor(p.y) + 0.5f), IM_COL32(255, 255, 255, 30));
    ImGui::Dummy(ImVec2(0, 1));
}

void DrawDockChrome() {
    ImGuiContext& g = *ImGui::GetCurrentContext();
    ImGuiWindow* focus = g.NavWindow;
    ImGuiDockNode* focusNode = focus ? focus->DockNode : nullptr;
    for (ImGuiWindow* w : g.Windows) {
        ImGuiDockNode* n = w->DockNode;
        if (!n || !w->DockIsActive || !w->WasActive || !n->TabBar || n->IsHiddenTabBar()) continue;
        const ImRect& bar = n->TabBar->BarRect;
        ImDrawList* dl = ImGui::GetForegroundDrawList(w->Viewport);
        bool focused = n == focusNode;
        if (focused) dl->AddRectFilled(ImVec2(bar.Min.x, bar.Max.y - 2.0f), ImVec2(bar.Max.x, bar.Max.y), AccentU32(255));
        else dl->AddLine(ImVec2(bar.Min.x, bar.Max.y - 0.5f), ImVec2(bar.Max.x, bar.Max.y - 0.5f), IM_COL32(255, 255, 255, 40));
    }
}
