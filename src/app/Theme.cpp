#include "app/Theme.h"
#include "imgui.h"
#include <cstdio>

static ImVec4 Hex(unsigned rgb, float a = 1.0f) {
    return ImVec4(((rgb >> 16) & 0xFF) / 255.0f, ((rgb >> 8) & 0xFF) / 255.0f, (rgb & 0xFF) / 255.0f, a);
}

void ApplyLeorixTheme(float dpiScale) {
    // One neutral graphite ramp; brass only marks the selection and the primary action.
    const ImVec4 bg = Hex(0x111111), panel = Hex(0x191919), panelAlt = Hex(0x222222);
    const ImVec4 border = Hex(0x2e2e2e), brass = Hex(0xd1a04f), brassDim = Hex(0x7d6130);
    const ImVec4 text = Hex(0xe9e8e4), muted = Hex(0x8c8b86);

    ImGuiStyle& s = ImGui::GetStyle();
    ImGui::StyleColorsDark(&s);
    s.WindowRounding = 0.0f; s.FrameRounding = 6.0f; s.GrabRounding = 6.0f; s.TabRounding = 6.0f;
    s.PopupRounding = 8.0f; s.ScrollbarRounding = 6.0f; s.ChildRounding = 6.0f;
    s.WindowBorderSize = 1.0f; s.FrameBorderSize = 0.0f; s.PopupBorderSize = 1.0f; s.TabBarBorderSize = 1.0f;
    s.WindowPadding = ImVec2(12, 12); s.FramePadding = ImVec2(10, 6); s.ItemSpacing = ImVec2(8, 8);
    s.ItemInnerSpacing = ImVec2(6, 6);
    s.ScrollbarSize = 10.0f; s.GrabMinSize = 12.0f;

    ImVec4* c = s.Colors;
    c[ImGuiCol_Text] = text;                 c[ImGuiCol_TextDisabled] = muted;
    c[ImGuiCol_WindowBg] = panel;            c[ImGuiCol_ChildBg] = panel;
    c[ImGuiCol_PopupBg] = panelAlt;          c[ImGuiCol_Border] = border;
    c[ImGuiCol_FrameBg] = panelAlt;          c[ImGuiCol_FrameBgHovered] = Hex(0x2a2a2a);
    c[ImGuiCol_FrameBgActive] = Hex(0x303030);
    c[ImGuiCol_TitleBg] = panel;             c[ImGuiCol_TitleBgActive] = panel;
    c[ImGuiCol_TitleBgCollapsed] = panel;    c[ImGuiCol_MenuBarBg] = bg;
    c[ImGuiCol_ScrollbarBg] = Hex(0x000000, 0.0f); c[ImGuiCol_ScrollbarGrab] = Hex(0x3a3a3a);
    c[ImGuiCol_ScrollbarGrabHovered] = Hex(0x4a4a4a); c[ImGuiCol_ScrollbarGrabActive] = brassDim;
    c[ImGuiCol_CheckMark] = brass;           c[ImGuiCol_SliderGrab] = Hex(0x8a8a86);
    c[ImGuiCol_SliderGrabActive] = brass;
    c[ImGuiCol_Button] = Hex(0x2a2a2a);      c[ImGuiCol_ButtonHovered] = Hex(0x353535);
    c[ImGuiCol_ButtonActive] = Hex(0x404040);
    c[ImGuiCol_Header] = Hex(0xd1a04f, 0.16f); c[ImGuiCol_HeaderHovered] = Hex(0xffffff, 0.06f);
    c[ImGuiCol_HeaderActive] = Hex(0xd1a04f, 0.26f);
    c[ImGuiCol_Separator] = border;          c[ImGuiCol_SeparatorHovered] = brassDim;
    c[ImGuiCol_SeparatorActive] = brass;
    c[ImGuiCol_ResizeGrip] = Hex(0x2e2e2e, 0.5f); c[ImGuiCol_ResizeGripHovered] = brassDim;
    c[ImGuiCol_ResizeGripActive] = brass;
    c[ImGuiCol_Tab] = bg;                    c[ImGuiCol_TabHovered] = Hex(0x2a2a2a);
    c[ImGuiCol_TabSelected] = panel;         c[ImGuiCol_TabSelectedOverline] = brass;
    c[ImGuiCol_TabDimmed] = bg;              c[ImGuiCol_TabDimmedSelected] = panel;
    c[ImGuiCol_TabDimmedSelectedOverline] = border;
    c[ImGuiCol_DockingPreview] = Hex(0xd1a04f, 0.35f);
    c[ImGuiCol_DockingEmptyBg] = bg;
    c[ImGuiCol_TextSelectedBg] = Hex(0xd1a04f, 0.30f);
    c[ImGuiCol_NavCursor] = brass;
    c[ImGuiCol_ModalWindowDimBg] = Hex(0x000000, 0.55f);

    s.ScaleAllSizes(dpiScale);
    s.FontScaleDpi = dpiScale;
}

void LoadLeorixFonts(float) {
    ImGuiIO& io = ImGui::GetIO();
    ImGui::GetStyle().FontSizeBase = 15.0f;
    // Segoe UI Variable where Windows ships it, plain Segoe UI otherwise, then ImGui's built-in font.
    const char* candidates[] = { "C:\Windows\Fonts\SegUIVar.ttf", "C:\Windows\Fonts\segoeui.ttf" };
    for (const char* path : candidates) {
        if (FILE* f = std::fopen(path, "rb")) {
            std::fclose(f);
            if (io.Fonts->AddFontFromFileTTF(path)) return;
        }
    }
    io.Fonts->AddFontDefaultVector();
}
