# Comparación de versiones
Prueba controlada en HotelDB_Pruebas: 326 filas antes y después; lecturas lógicas 31 → 27; duración observada 77 → 58 ms; CPU 0 → 16 ms; lecturas físicas 0 → 12. Las condiciones de caché difieren; la reducción de lecturas lógicas (12.90 %) y la eliminación de Sort en Pago y Consumo son evidencia más sólida que la reducción temporal observada (24.68 %). Se observaron Index Scan no agrupados, no Index Seek.

HotelDB original: 10 tablas, 1 vista, 1 función, 5 procedimientos, 3 triggers, 8 índices adicionales, 2 roles, 1 sinónimo. Job_Mantenimiento_HotelDB habilitado con 3 steps y schedule Diario 02:00 AM habilitado. Respaldo v2.0 validado con VERIFYONLY. La prueba sin índices reconstruye el escenario previo, no constituye una medición histórica de v1.0.
