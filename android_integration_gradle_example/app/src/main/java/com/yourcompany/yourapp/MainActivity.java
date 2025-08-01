// Example MainActivity.java for Breakpad integration

package com.yourcompany.yourapp;

import androidx.appcompat.app.AppCompatActivity;
import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.TextView;
import android.widget.Toast;
import java.io.File;

public class MainActivity extends AppCompatActivity {

    // Used to load the 'yourapp' library on application startup.
    static {
        System.loadLibrary("yourapp");
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        // Example of a call to a native method
        TextView tv = findViewById(R.id.sample_text);
        tv.setText(stringFromJNI());

        // Initialize Breakpad
        initializeBreakpad();

        // Test crash button (for testing only!)
        Button crashButton = findViewById(R.id.crash_button);
        crashButton.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Toast.makeText(MainActivity.this, "Triggering crash in 2 seconds...", Toast.LENGTH_SHORT).show();
                // Give user time to see the toast
                crashButton.postDelayed(new Runnable() {
                    @Override
                    public void run() {
                        testCrash();
                    }
                }, 2000);
            }
        });
    }

    private void initializeBreakpad() {
        // Create crash reports directory
        File crashDir = new File(getFilesDir(), "crashes");
        if (!crashDir.exists()) {
            crashDir.mkdirs();
        }

        // Initialize Breakpad with crash directory path
        initBreakpad(crashDir.getAbsolutePath());
        
        Toast.makeText(this, "Breakpad initialized at: " + crashDir.getAbsolutePath(), 
                       Toast.LENGTH_LONG).show();
    }

    /**
     * A native method that returns a greeting string from C++.
     */
    public native String stringFromJNI();

    /**
     * Initialize Breakpad crash reporting
     * @param dumpPath Directory path where crash dumps will be written
     */
    public native void initBreakpad(String dumpPath);

    /**
     * Test crash function (for testing only - remove in production)
     */
    public native void testCrash();
}