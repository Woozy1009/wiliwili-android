package cn.xfangfang.wiliwili.android;

import android.content.Context;
import android.util.Log;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.Enumeration;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/**
 * Unpacks bundled resources from APK assets into a fixed directory that
 * borealis reads via BRLS_RESOURCES (see borealis library/CMakeLists.txt
 * PLATFORM_ANDROID branch). Runs once on first launch; subsequent launches
 * skip if the marker file exists.
 */
public class ResourceUnpacker {

    private static final String TAG = "WiliwiliResources";
    // Must match BRLS_RESOURCES_DIR in borealis/library/CMakeLists.txt
    public static final String RESOURCES_DIR =
            "/data/data/cn.xfangfang.wiliwili.android/files/resources";
    private static final String MARKER = RESOURCES_DIR + "/.unpacked_v1";

    public static void unpackIfNeeded(Context context) {
        File marker = new File(MARKER);
        if (marker.exists()) {
            Log.i(TAG, "resources already unpacked");
            return;
        }
        long start = System.currentTimeMillis();
        try {
            // APK assets are zipped; read the APK itself as a zip archive
            String apkPath = context.getApplicationInfo().sourceDir;
            try (ZipFile zip = new ZipFile(apkPath)) {
                Enumeration<? extends ZipEntry> entries = zip.entries();
                while (entries.hasMoreElements()) {
                    ZipEntry entry = entries.nextElement();
                    String name = entry.getName();
                    if (!name.startsWith("assets/resources/")) continue;
                    // assets/resources/xxx -> <filesDir>/resources/xxx
                    String relative = name.substring("assets/".length());
                    File outFile = new File(RESOURCES_DIR,
                            relative.substring("resources/".length()));
                    if (entry.isDirectory()) {
                        outFile.mkdirs();
                        continue;
                    }
                    outFile.getParentFile().mkdirs();
                    try (InputStream in = zip.getInputStream(entry);
                         OutputStream out = new FileOutputStream(outFile)) {
                        byte[] buf = new byte[8192];
                        int n;
                        while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
                    }
                }
            }
            marker.getParentFile().mkdirs();
            marker.createNewFile();
            Log.i(TAG, "unpacked resources in " + (System.currentTimeMillis() - start) + "ms");
        } catch (IOException e) {
            Log.e(TAG, "failed to unpack resources", e);
        }
    }
}