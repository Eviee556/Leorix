#pragma once
// Leorix value widgets. Drop-in replacements for ImGui's sliders, drags and checkbox with the same
// arguments and return values, drawn as a single hairline row: label left, value right, a 2px track
// along the bottom with a filled segment and a square notch. Typing, clamping, formats and
// logarithmic ranges come from ImGui's own behaviour, so call sites keep working unchanged.
// Ctrl+click or double-click types a value; drags hold Alt for fine steps (ImGui's drag modifier).
#include "imgui.h"

namespace lx {
bool SliderFloat(const char* label, float* v, float vMin, float vMax, const char* fmt = "%.3f", ImGuiSliderFlags flags = 0);
bool SliderInt(const char* label, int* v, int vMin, int vMax, const char* fmt = "%d", ImGuiSliderFlags flags = 0);
bool DragFloat(const char* label, float* v, float speed = 1.0f, float vMin = 0.0f, float vMax = 0.0f, const char* fmt = "%.3f", ImGuiSliderFlags flags = 0);
bool DragInt(const char* label, int* v, float speed = 1.0f, int vMin = 0, int vMax = 0, const char* fmt = "%d", ImGuiSliderFlags flags = 0);
bool SliderFloat2(const char* label, float* v, float vMin, float vMax, const char* fmt = "%.3f", ImGuiSliderFlags flags = 0);
bool SliderFloat3(const char* label, float* v, float vMin, float vMax, const char* fmt = "%.3f", ImGuiSliderFlags flags = 0);
bool DragFloat2(const char* label, float* v, float speed = 1.0f, float vMin = 0.0f, float vMax = 0.0f, const char* fmt = "%.3f", ImGuiSliderFlags flags = 0);
bool DragFloat3(const char* label, float* v, float speed = 1.0f, float vMin = 0.0f, float vMax = 0.0f, const char* fmt = "%.3f", ImGuiSliderFlags flags = 0);
// Square tick box: hairline outline, accent square inside when on, label to the right.
bool Checkbox(const char* label, bool* v);
}
