#pragma once
// Leorix theme: near-black panels, hairline borders, flat square chrome and one cold accent.
// Every accent-coloured pixel in the app comes from the constants below so they cannot drift apart.
#include "imgui.h"

// Signal cyan #4cc9e0. Cold and bright against near-black panels, it reads as an instrument trace and
// is nowhere near the warm orange and brown of skin, wood and the sky presets that sit under it in the viewport.
constexpr unsigned kAccentRGB    = 0x4cc9e0;
constexpr unsigned kAccentDimRGB = 0x24616d;   // pressed / dragged states
constexpr unsigned kAccentInkRGB = 0x05161a;   // text drawn on a solid accent fill

constexpr ImVec4 AccentVec(float a = 1.0f) { return ImVec4(0x4c / 255.0f, 0xc9 / 255.0f, 0xe0 / 255.0f, a); }
inline ImU32 AccentU32(int alpha = 255) { return IM_COL32(0x4c, 0xc9, 0xe0, alpha); }
constexpr ImVec4 kAccent = AccentVec();
constexpr ImVec4 kAccentDim = ImVec4(0x24 / 255.0f, 0x61 / 255.0f, 0x6d / 255.0f, 1.0f);
constexpr ImVec4 kAccentMid = ImVec4(0x2f / 255.0f, 0x84 / 255.0f, 0x94 / 255.0f, 1.0f);   // primary button hover

// Text roles. Primary for values, secondary for labels, muted for hints and units.
constexpr ImVec4 kTextPrimary   = ImVec4(0.902f, 0.910f, 0.922f, 1.0f);   // #e6e8eb
constexpr ImVec4 kTextSecondary = ImVec4(0.604f, 0.631f, 0.671f, 1.0f);   // #9aa1ab
constexpr ImVec4 kTextMuted     = ImVec4(0.373f, 0.400f, 0.439f, 1.0f);   // #5f6670

void ApplyLeorixTheme(float dpiScale);
void LoadLeorixFonts(float dpiScale);

// Section title: a short leading rule, the name in small muted text, then a hairline to the edge.
void SectionHeader(const char* label);
// Flat rectangular toggle. `on` gets a faint accent fill and a 2px accent rule along the bottom.
bool FlatToggle(const char* label, bool on, ImVec2 size = ImVec2(0, 0));
// Collapsing section header with a quiet fill (the accent fill is reserved for selected rows).
bool CollapseHeader(const char* label, ImGuiTreeNodeFlags flags = 0);
// Thin rule that keeps the panel's own width; used between tool groups.
void HairRule();
// Adds the accent underline to the focused dock panel's title strip. Call once per frame after all windows.
void DrawDockChrome();
