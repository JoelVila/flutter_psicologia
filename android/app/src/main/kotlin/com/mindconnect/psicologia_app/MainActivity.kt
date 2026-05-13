package com.mindconnect.psicologia_app

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import android.content.Intent
import android.content.ComponentCallbacks2
import android.os.Bundle
import android.util.Log

class MainActivity: FlutterFragmentActivity() {

    companion object {
        private const val TAG = "MindConnect"
        // Variable global para saber si el usuario fue a Stripe
        var isGoingToStripe = false
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d(TAG, "MainActivity.onCreate")
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        isGoingToStripe = false
        Log.d(TAG, "MainActivity.onNewIntent: ${intent.data}")
    }

    override fun onResume() {
        super.onResume()
        isGoingToStripe = false
        Log.d(TAG, "MainActivity.onResume")
    }

    override fun onPause() {
        super.onPause()
        Log.d(TAG, "MainActivity.onPause - going to background")
    }

    // CRÍTICO: Interceptar la señal de trim de memoria ANTES de que llegue al FlutterEngine
    // Cuando el usuario va a Stripe y el sistema manda TRIM_MEMORY_COMPLETE,
    // esto destruye el OpenGLRenderer. Bloqueamos ese evento para mantener el engine vivo.
    override fun onTrimMemory(level: Int) {
        Log.d(TAG, "onTrimMemory level=$level")
        
        // Permitir solo niveles seguros (liberación suave de caché UI)
        // TRIM_MEMORY_UI_HIDDEN = 20 -> OK
        // TRIM_MEMORY_RUNNING_MODERATE = 5 -> OK  
        // TRIM_MEMORY_RUNNING_LOW = 10 -> OK
        // TRIM_MEMORY_RUNNING_CRITICAL = 15 -> BLOQUEADO
        // TRIM_MEMORY_BACKGROUND = 40 -> BLOQUEADO (destruye renderer)
        // TRIM_MEMORY_MODERATE = 60 -> BLOQUEADO
        // TRIM_MEMORY_COMPLETE = 80 -> BLOQUEADO (el que causa el crash)
        
        if (level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL) {
            Log.d(TAG, "onTrimMemory level=$level - BLOCKED to preserve Flutter engine")
            // NO llamamos a super.onTrimMemory() para que el engine de Flutter
            // no destruya el contexto de OpenGLRenderer
            return
        }
        
        super.onTrimMemory(level)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        Log.d(TAG, "onSaveInstanceState")
    }

    override fun onRestoreInstanceState(savedInstanceState: Bundle) {
        super.onRestoreInstanceState(savedInstanceState)
        Log.d(TAG, "onRestoreInstanceState")
    }
}
