<?php


use App\Http\Controllers\Api\MetricasPublicasController;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\SincronizacionController;
use App\Http\Controllers\Api\SesionAnonimaController;

// Agrupamos las rutas bajo un prefijo profesional y versionado
Route::prefix('v1/sincronizacion')->group(function () {
    
    // Flujo de Descarga (Pull) - Para que la tablet obtenga los catálogos al conectarse
    Route::get('/catalogos', [SincronizacionController::class, 'descargarCatalogos']);
    
    // Flujo de Subida (Push) - El endpoint masivo para recibir todo el progreso offline
    Route::post('/push', [SincronizacionController::class, 'sincronizarDatos']);
    // Ping en vivo
    Route::post('/vivo', [SincronizacionController::class, 'respaldoEnVivo']);

});


Route::prefix('v1/sesiones')->group(function () {
    Route::post('/generar', [SesionAnonimaController::class, 'generarToken']);
    Route::post('/validar', [SesionAnonimaController::class, 'validarRecuperacion']);
});


Route::prefix('v1/metricas')->group(function () {
    Route::get('/publicas/resumen', [MetricasPublicasController::class, 'obtenerResumen']);
});