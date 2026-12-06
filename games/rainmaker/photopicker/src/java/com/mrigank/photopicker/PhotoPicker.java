package com.mrigank.photopicker;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.media.ExifInterface;
import android.net.Uri;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;

// Rainmaker's photo picker: the player chooses a picture from the phone; we keep a square crop of it.
// Lua asks for it through the native extension (pick, then poll until done or failed).
public class PhotoPicker {
    public static final int IDLE = 0, PICKING = 1, DONE = 2, FAILED = 3;
    public static volatile int state = IDLE;
    static volatile String dest;

    public static void pick(final Activity activity, final String path) {
        dest = path;
        state = PICKING;
        activity.runOnUiThread(new Runnable() {
            public void run() {
                try {
                    activity.startActivity(new Intent(activity, PickerActivity.class));
                } catch (Throwable t) {
                    state = FAILED;
                }
            }
        });
    }

    public static int poll() {
        return state;
    }

    // decode (downsampled), turn upright, crop a square (a little above centre, where faces are), save as JPEG
    static boolean save(Activity a, Uri uri, String path) {
        if (uri == null || path == null) return false;
        try {
            BitmapFactory.Options o = new BitmapFactory.Options();
            o.inJustDecodeBounds = true;
            InputStream in = a.getContentResolver().openInputStream(uri);
            BitmapFactory.decodeStream(in, null, o);
            in.close();
            if (o.outWidth <= 0 || o.outHeight <= 0) return false;
            int side = Math.min(o.outWidth, o.outHeight);
            int sample = 1;
            while (side / (sample * 2) >= 512) sample *= 2;
            BitmapFactory.Options o2 = new BitmapFactory.Options();
            o2.inSampleSize = sample;
            in = a.getContentResolver().openInputStream(uri);
            Bitmap b = BitmapFactory.decodeStream(in, null, o2);
            in.close();
            if (b == null) return false;

            int rot = 0;
            try {
                in = a.getContentResolver().openInputStream(uri);
                ExifInterface ex = new ExifInterface(in);
                int ori = ex.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL);
                in.close();
                if (ori == ExifInterface.ORIENTATION_ROTATE_90) rot = 90;
                else if (ori == ExifInterface.ORIENTATION_ROTATE_180) rot = 180;
                else if (ori == ExifInterface.ORIENTATION_ROTATE_270) rot = 270;
            } catch (Throwable t) {
                rot = 0;
            }
            if (rot != 0) {
                Matrix r = new Matrix();
                r.postRotate(rot);
                Bitmap turned = Bitmap.createBitmap(b, 0, 0, b.getWidth(), b.getHeight(), r, true);
                if (turned != b) b.recycle();
                b = turned;
            }

            int w = b.getWidth(), h = b.getHeight();
            int s = Math.min(w, h);
            int x = (w - s) / 2;
            int y = (h - s) / 4;
            Matrix m = new Matrix();
            float sc = Math.min(1f, 384f / s);
            m.postScale(sc, sc);
            Bitmap crop = Bitmap.createBitmap(b, x, y, s, s, m, true);

            File f = new File(path);
            File dir = f.getParentFile();
            if (dir != null) dir.mkdirs();
            FileOutputStream out = new FileOutputStream(f);
            crop.compress(Bitmap.CompressFormat.JPEG, 90, out);
            out.close();
            if (crop != b) crop.recycle();
            b.recycle();
            return true;
        } catch (Throwable t) {
            return false;
        }
    }
}
