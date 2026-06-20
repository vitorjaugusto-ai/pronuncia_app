package com.example.pronuncia_app

import android.content.Intent
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.pronuncia_app/speech"
    private var speechRecognizer: SpeechRecognizer? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startListening") {
                startListening(result)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun startListening(result: MethodChannel.Result) {
        pendingResult = result

        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            result.error("UNAVAILABLE", "Reconhecimento não disponível", null)
            pendingResult = null
            return
        }

        // Criar recognizer apenas se não existir
        if (speechRecognizer == null) {
            speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this)
            speechRecognizer?.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {}
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                
                override fun onError(error: Int) {
                    val errorMessage = when (error) {
                        SpeechRecognizer.ERROR_NO_MATCH -> "Não entendi. Tente novamente."
                        SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "Tempo esgotado. Fale mais alto."
                        SpeechRecognizer.ERROR_AUDIO -> "Erro de áudio."
                        SpeechRecognizer.ERROR_NETWORK -> "Erro de rede."
                        SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Timeout de rede."
                        SpeechRecognizer.ERROR_CLIENT -> "Erro no cliente."
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Permissão negada."
                        SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "Recognizer ocupado."
                        SpeechRecognizer.ERROR_SERVER -> "Erro no servidor."
                        else -> "Erro: $error"
                    }
                    
                    pendingResult?.error("SPEECH_ERROR", errorMessage, null)
                    pendingResult = null
                    
                    // Destruir após erro
                    speechRecognizer?.destroy()
                    speechRecognizer = null
                }
                
                override fun onResults(results: Bundle?) {
                    // SIMPLIFICADO: Aceitar qualquer resultado
                    val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val spokenText = if (matches != null && matches.isNotEmpty()) matches[0] else ""
                    
                    val scores = results?.getFloatArray(SpeechRecognizer.CONFIDENCE_SCORES)
                    val confidence = if (scores != null && scores.isNotEmpty()) scores[0].toDouble() else 0.0
                    
                    val resultMap = HashMap<String, Any>()
                    resultMap["text"] = spokenText
                    resultMap["confidence"] = confidence
                    
                    pendingResult?.success(resultMap)
                    pendingResult = null
                    
                    // Destruir após sucesso
                    speechRecognizer?.destroy()
                    speechRecognizer = null
                }
                
                override fun onPartialResults(partialResults: Bundle?) {}
                override fun onEvent(eventType: Int, params: Bundle?) {}
            })
        }

        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-US")
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        }

        speechRecognizer?.startListening(intent)
    }

    override fun onDestroy() {
        speechRecognizer?.destroy()
        speechRecognizer = null
        super.onDestroy()
    }
}