package com.xelil.sebat

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    // Uygulama Diyanet vakitlerini çekmiş olabilir; çıkarken widget'ı tazele.
    override fun onPause() {
        super.onPause()
        PrayerWidget.refresh(this)
    }
}
