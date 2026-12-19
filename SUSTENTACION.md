# Sustentación de Comercial Nova

**Video público de YouTube:** [https://youtu.be/JsnuIQYQYZQ](https://youtu.be/JsnuIQYQYZQ)

Demostración individual de ocho minutos. Abrir las dos bases de la misma ejecución y explicar cada decisión con los resultados del motor.

## 1 · ¿Por qué puede fallar el cierre si la base sigue disponible? · 0–2 min

Mostrar el diagrama y recorrer la venta 101. Dos cuadernos a S/ 12,50 descuentan dos unidades de las cien originales. Explicar por qué el precio se guarda en Venta. Mostrar los errores 229 y 2627 en la salida de 01. Distinguir la protección del rol Caja de la reversión del descuento por clave duplicada. Relacionar modelo y consultas con sesiones 1–4, vista con 5–7 y procedimiento, permisos y transacción con 9–13.

## 2 · ¿Qué copia conserva cada operación? · 2–4 min

Ejecutar el proyecto y abrir su nueva evidencia. Señalar D, I, I, L, L en el historial y los cinco tamaños. Explicar la frecuencia propuesta y por qué una copia en el mismo disco no cubre un desastre. Mostrar que la venta 102 ya está en la diferencial y que 103 se confirma después. Explicar por qué la última diferencial compatible basta. Vincular con la sesión 14.

## 3 · ¿Qué se perdería con otra decisión? · 4–6 min

Mostrar FULL en el resultado y comparar los tres modelos. Abrir 03 y localizar el corte seguro anterior al error, el DELETE y COMMIT. Ejecutar contraste.sql sobre el origen. Identificar los S/ 90 y S/ 50 ausentes. Con SIMPLE y la diferencial disponible quedarían 101 y 102. Con FULL hasta el primer registro quedaría también 103. Explicar por qué aún se necesita el segundo registro. Vincular con la sesión 15.

## 4 · ¿Cómo demostramos que la recuperación es correcta? · 6–8 min

Seguir MOVE, NORECOVERY y STOPAT en pantalla. Cambiar a la base _Rec y repetir contraste.sql. La existencia inicial inferida vuelve a 100 cuadernos y 50 agendas. Contrastar con 96 y 47 en el origen dañado. Mostrar CHECKDB, EXCEPT y el permiso de borrado en cero. Cerrar explicando qué revisar antes de reabrir la caja y por qué el ensayo no mide una caída de toda la sede.



## Preguntas para ensayar

- **¿Por qué no basta contar filas?** Una venta cambiada por otra mantendría el conteo. EXCEPT compara también los valores y se aplica en ambos sentidos.
- **¿Qué pasa si se restaura sin el límite?** Se reproduce el borrado confirmado. Una base íntegra físicamente puede tener un cierre comercial equivocado.
- **¿Fue necesario restaurar sobre el original?** Se usaron archivos distintos para poder comparar y conservar el origen.
- **¿Las copias temporales recuperaron las ventas?** Solo sirvieron para comparar. RESTORE leyó exclusivamente la completa, la última diferencial y los dos TRN.
- **¿Hubo cero pérdida?** En esta prueba se conservaron todas las operaciones previas. No se puede prometer ese resultado si se pierde el registro activo.

## Verificación antes de entregar

| Criterio | Puntos | Comprobación |
|---|---:|---|
| Diagnóstico | 2 | Explicar riesgos, diagrama y permisos. |
| Copias | 4 | Mostrar archivos, historial, frecuencia y verificación. |
| Modo | 2 | Justificar FULL con el ejemplo de 104. |
| Restauración | 2 | Comparar las dos bases y demostrar igualdad con el corte. |
| GitHub | 4 | Completar autoría, publicar README en raíz y probar acceso docente. |
| Seguimiento | 3 | Conservar evidencia auténtica de asistencia, participación, avances y comentarios del docente. |

El enlace a entregar corresponde a la raíz del repositorio. Verificar que se vean ambos diagramas y que funcionen los enlaces relativos. Mantener los registros privados de clase fuera del repositorio público.

