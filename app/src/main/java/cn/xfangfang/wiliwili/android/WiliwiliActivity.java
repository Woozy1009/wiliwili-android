package cn.xfangfang.wiliwili.android;

import org.libsdl.app.SDLActivity;

/**
 * wiliwili Android entry point.
 *
 * SDL2 is statically linked into libwiliwili.so, so we only load
 * libwiliwili.so and let SDL find the exported SDL_main symbol (provided
 * by wiliwili's main.cpp via SDL_main.h under __SDL2__).
 */
public class WiliwiliActivity extends SDLActivity {

    @Override
    public void onCreate(android.os.Bundle savedInstanceState) {
        // Unpack bundled UI resources before the native library starts
        ResourceUnpacker.unpackIfNeeded(this);
        super.onCreate(savedInstanceState);
    }

    /**
     * SDL2 is statically linked into libwiliwili.so, so we must NOT let
     * SDLActivity try to System.loadLibrary("SDL2") (there is no separate
     * libSDL2.so). Return only our own library.
     */
    @Override
    protected String[] getLibraries() {
        return new String[] { "wiliwili" };
    }

    /**
     * Full path to the shared object containing SDL_main.
     */
    @Override
    protected String getMainSharedObject() {
        return getContext().getApplicationInfo().nativeLibraryDir + "/libwiliwili.so";
    }

    @Override
    protected String getMainFunction() {
        return "SDL_main";
    }
}