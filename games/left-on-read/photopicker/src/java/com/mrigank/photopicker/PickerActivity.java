package com.mrigank.photopicker;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

// Invisible: opens the system's photo chooser, saves the result, closes.
public class PickerActivity extends Activity {
    private static final int REQ = 7711;

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        if (saved != null) return;   // recreated while the chooser is open: wait for its result
        try {
            Intent i = new Intent(Intent.ACTION_GET_CONTENT);
            i.setType("image/*");
            i.addCategory(Intent.CATEGORY_OPENABLE);
            startActivityForResult(Intent.createChooser(i, "Choose your photo"), REQ);
        } catch (Throwable t) {
            PhotoPicker.state = PhotoPicker.FAILED;
            finish();
        }
    }

    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        if (request != REQ) return;
        boolean ok = result == RESULT_OK && data != null && data.getData() != null
                && PhotoPicker.save(this, data.getData(), PhotoPicker.dest);
        PhotoPicker.state = ok ? PhotoPicker.DONE : PhotoPicker.FAILED;
        finish();
    }
}
