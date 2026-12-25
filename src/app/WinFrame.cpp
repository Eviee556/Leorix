#include <SDL3/SDL.h>
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

// Match the window frame to the app instead of the user's Windows accent colour (Windows 11 only, ignored elsewhere).
void StyleWindowFrame(SDL_Window* window) {
    HWND hwnd = (HWND)SDL_GetPointerProperty(SDL_GetWindowProperties(window), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nullptr);
    HMODULE dwm = LoadLibraryA("dwmapi.dll");
    if (!hwnd || !dwm) return;
    typedef HRESULT (WINAPI* SetAttr)(HWND, DWORD, LPCVOID, DWORD);
    SetAttr set = (SetAttr)(void*)GetProcAddress(dwm, "DwmSetWindowAttribute");
    if (set) {
        BOOL dark = TRUE;
        COLORREF caption = RGB(0x11, 0x11, 0x11), border = RGB(0x2e, 0x2e, 0x2e), text = RGB(0xe9, 0xe8, 0xe4);
        set(hwnd, 20, &dark, sizeof dark);        // DWMWA_USE_IMMERSIVE_DARK_MODE
        set(hwnd, 35, &caption, sizeof caption);  // DWMWA_CAPTION_COLOR
        set(hwnd, 34, &border, sizeof border);    // DWMWA_BORDER_COLOR
        set(hwnd, 36, &text, sizeof text);        // DWMWA_TEXT_COLOR
    }
    FreeLibrary(dwm);
}
#else
void StyleWindowFrame(SDL_Window*) {}
#endif
