# EF 30627 · Recuperación de ventas de Comercial Nova

**Video público de YouTube:** [https://youtu.be/JsnuIQYQYZQ](https://youtu.be/JsnuIQYQYZQ)

**ISIL · Programación Avanzada de Base de Datos · 202620 · Sesión 16 · 40 %**

**Trabajo individual · Anthony Fernando Alcantara Valencia**

**Sección 4606 · Docente Wilder Julio Espinoza Bravo**

El autor asume el diseño del modelo, la administración de copias, la recuperación y las pruebas de integridad.

[Prueba integral del motor](evidencias/Nova_94155691e5.txt) · [Prueba de reapertura](sql/05_reapertura.sql)

## Caso y objetivo

Comercial Nova es una tienda ficticia de útiles que registra una línea de producto por operación. Una cuenta privilegiada borra las ventas de Tienda Norte. La caja sigue mostrando datos aparentemente válidos, pero el cierre pierde **S/ 140** y las existencias siguen descontadas. El objetivo es recuperar todas las operaciones confirmadas hasta el instante anterior al error y demostrar que clientes, precios históricos, stock y permisos siguen siendo correctos.

| Estado comprobado | Operaciones | Ventas | Total |
|---|---|---:|---:|
| Antes | 101, 102, 103, 104 | 4 | S/ 195,00 |
| Tras el borrado | 101, 103 | 2 | S/ 55,00 |
| Restauración paralela | 101, 102, 103, 104 | 4 | S/ 195,00 |

[Salida original del motor mediante el ejecutor](evidencias/Nova_7cb3c90c26.txt) · [Preparación de la exposición](SUSTENTACION.md)

## 1. Diagnóstico y mapa de componentes

~~~mermaid
erDiagram
    CLIENTE ||--o{ VENTA : realiza
    PRODUCTO ||--o{ VENTA : figura_en
    CLIENTE {
        int id PK
        nvarchar nombre
    }
    PRODUCTO {
        int id PK
        nvarchar nombre
        decimal precio
        int stock
    }
    VENTA {
        int id PK
        int cliente FK
        int producto FK
        int cantidad
        decimal precio
        datetime2 fecha
    }
~~~

[Modelo físico y pruebas](sql/01_modelo.sql). Las claves foráneas impiden referencias inexistentes. Cada venta conserva el precio pactado aunque cambie el catálogo. Los importes usan decimales y los controles CHECK excluyen precios o cantidades no positivos y stock negativo. Las claves primarias aportan índices para localizar las filas. Con cuatro ventas no hay evidencia para justificar más índices.

El rol Caja consulta la vista Resumen y ejecuta Vender. El procedimiento descuenta existencias solo si alcanzan e inserta la venta en la misma transacción. Si falla la inserción, revierte el descuento. La vista reúne cliente, producto e importe para el cierre. El usuario de prueba carece de inicio de sesión y no puede modificar directamente Venta. La cadena de propiedad común permite operar mediante el procedimiento. No se requiere un cursor ni duplicar el descuento con un desencadenante.

| Riesgo | Impacto | Prevención y respuesta |
|---|---|---|
| Falla de disco | Datos y registro inaccesibles | Guardar copias en otro medio y reconstruir en equipo sano desde la última cadena disponible. |
| Falla de software | Operación parcial o corrupción | Revertir errores de transacción. Ante daños persistentes, aislar la aplicación, restaurar una versión sana y comprobar integridad. |
| DELETE sin filtro correcto | Faltan ventas confirmadas | Restringir DML directo. Recuperar en paralelo y conciliar los identificadores. |
| UPDATE incorrecto | Stock o precio plausible pero falso | Restringir escrituras y comparar con el corte anterior. CHECK no detecta todo valor positivo erróneo. |
| Virus | Archivos y respaldos conectados comprometidos | Aislar el equipo, usar una copia desconectada anterior a la infección y validar en un entorno limpio. |
| Desastre en el local | Pérdida simultánea de equipos | Conservar una cadena completa fuera de la sede y ensayar su recuperación en otra instancia. |

## 2. Estrategia de respaldo · sesión 14

Se propone operar con ventas continuas y tolerar como máximo 15 minutos de pérdida ante la caída del servidor. El objetivo de reanudación es una hora, sujeto a ensayos con volumen real. Ambos son supuestos de diseño. La prueba local comprime el calendario en una ejecución manual de T-SQL, alternativa al asistente que deja visible cada opción.

| Copia de la base comercial | Frecuencia propuesta | Decisión |
|---|---|---|
| Completa | Domingo 00:00 | Establece la base semanal e incluye esquema, datos, procedimientos, vistas y permisos de la base. |
| Diferencial | Lunes a sábado 00:00 | Acumula cambios desde la completa base. Solo hace falta la última compatible previa al punto elegido. |
| Registro | Cada 15 minutos, todos los días | Conserva el orden de transacciones y permite recuperar operaciones entre copias de datos. |

El responsable de respaldo debe enviar cada archivo a almacenamiento independiente, verificarlo y registrar su hora. Conservar cuatro ciclos semanales completos con sus registros y una copia externa desconectada diaria. Evitar retirar la base de un diferencial vigente. Revisar faltantes y espacio en cada turno, avisar si pasan 15 minutos sin copia de registro y ensayar una restauración semanal. Si solo sobrevive la copia externa diaria, la pérdida puede alcanzar un día. Para cubrir también la pérdida de la sede con el objetivo de 15 minutos se deben transferir los registros fuera de ella con esa frecuencia y comprobar su recepción.

[Generación de copias](sql/02_copias.sql). Se generan cinco archivos con CHECKSUM. Para comparar las bases diferenciales como en T14 se toma previa.bak antes de la venta 102 y cambios.bak después. Ambas comparten differential_base_lsn 37000000060000001. Solo se restaura cambios.bak sobre base.bak, seguida de los dos registros. La primera diferencial se conserva únicamente para la comparación. Se descartó el respaldo por archivos o grupos de archivos porque los datos del caso se concentran en un solo archivo y se necesita recuperar toda la base. El historial de msdb identifica D, I y L. En la ejecución documentada el último LSN del primer registro coincide con el primero del segundo, 37000000081600001. VERIFYONLY comprueba la legibilidad de los respaldos. La restauración y las consultas posteriores son las pruebas de que los datos sirven para continuar.

## 3. Elección del modo · sesión 15

| Modelo | Registro y restauración | Aplicación a Nova |
|---|---|---|
| SIMPLE | Sin copias del registro. Permite volver a una completa o diferencial disponible. | Desde la diferencial faltarían 103 y 104, por S/ 80. Adecuado si esos cambios se pudieran reconstruir. |
| BULK_LOGGED | Admite copias del registro y registro mínimo en ciertas cargas masivas. Si una copia contiene esas operaciones, no se puede elegir un punto intermedio en ella. | No hay cargas masivas que justifiquen esa limitación. |
| FULL | Permite recuperar hasta un punto cubierto por la cadena de registros. Requiere respaldarlos y vigilar el crecimiento del archivo. | Se necesita conservar 104 y excluir el DELETE posterior dentro de la misma copia. |

Se configura FULL antes de la primera copia completa y se consulta sys.databases al inicio y al final. Cambiar el modo por sí solo no inicia una estrategia de copias. Si falta un registro necesario, se detiene la recuperación en el último punto alcanzable o se busca otra base válida que cubra el salto.

## 4. Contingencia y recuperación · sesiones 14 y 15

~~~mermaid
flowchart LR
 A[Completa · 101] --> B[Última diferencial · 102]
 B --> C[Registro 1 · 103]
 C --> D[Registro 2 · 104]
 D --> E[Detener antes de ErrorCaja]
 E --> F[Base recuperada · 195 soles]
 D --> G[DELETE confirmado · 55 soles]
~~~

1. Guardar las tres tablas en temporales de sesión para comparar. Estas tablas sirven únicamente de referencia para el ensayo.
2. [Simular y restaurar](sql/03_incidente_restauracion.sql). Tras volver al contexto privilegiado se confirma el borrado de las ventas 102 y 104. No puede deshacerse con un ROLLBACK posterior. Se respalda el registro aún accesible.
3. Restaurar la completa en otra base con MOVE para separar archivos físicos. Aplicar la diferencial y el primer registro en NORECOVERY para aceptar más copias. Usar el mismo STOPAT en ambos registros y RECOVERY en el segundo. El servidor guardó el corte a las 21:23:45.117, después de confirmar 104. El borrado empezó a las 21:23:46.120. Las pausas separan los eventos del ensayo. En producción se debe investigar la hora del incidente antes de elegir el corte.
4. [Validar](sql/04_validacion.sql). CHECKDB revisa la integridad interna. EXCEPT en ambos sentidos detecta faltantes, sobrantes y cambios de valores en las tres tablas con claves únicas. La vista confirma el cierre y el rol vuelve a consultarse. El origen queda disponible para investigar.
5. En servicio real, detener escrituras, preservar el tramo final del registro si es posible, revisar operaciones legítimas posteriores al error y conciliarlas antes de redirigir la aplicación. Autorizar la reapertura solo tras validar caja, stock y acceso. El ensayo termina antes de cambiar conexiones.

## Reproducción

En Windows con SQL Server Express LocalDB 2019 y PowerShell 7, abrir la carpeta del proyecto. Usar una cuenta con permiso para crear una instancia local y escribir en su perfil. Ejecutar la primera orden solo si la instancia EF30627 aún no existe.

~~~powershell
SqlLocalDB create EF30627
SqlLocalDB start EF30627
./ejecutar.ps1
~~~

[El ejecutor](ejecutar.ps1) solo envía los lotes SQL y guarda sus resultados. Sustituye LABNOVA por un nombre único y CARPETA por una ruta local. Mantiene una sola conexión para conservar las temporales. No ejecutar los archivos sin sustituir esos valores. Cada corrida conserva dos bases nuevas y los archivos bajo %LOCALAPPDATA%\EF30627\identificador. La consola indica la ruta. No subir los archivos de datos ni las copias al repositorio.

Revisar en orden 01 a 05. El archivo de evidencias debe terminar en «FIN | Todas las comprobaciones superadas». Si falta, examinar el error en consola, revisar espacio, instancia y permisos, y repetir con un identificador nuevo. En SSMS se pueden inspeccionar las dos bases conectándose a (localdb)\EF30627 con autenticación de Windows y ejecutando [la consulta de contraste](contraste.sql) en cada una.

## Conclusiones

El error 229 constató el límite de acceso. El error 2627 dejó 98 cuadernos, lo que demuestra que el descuento duplicado se revirtió. Aun así, una cuenta privilegiada pudo confirmar una operación equivocada. Recuperar solo hasta el primer registro habría dejado tres ventas por S/ 145. Aplicar completo el segundo habría repetido el daño. Elegir el punto correcto permitió recuperar también la venta 104 y conciliar 94 cuadernos y 46 agendas. La prueba local demuestra recuperación lógica. La programación periódica, la copia externa y los tiempos a escala real quedan como medidas operativas propuestas.
 

## Segunda verificación del 18 de diciembre

[Registro completo de la nueva ejecución](evidencias/Nova_b99fee93f5.txt). Se repitió el ensayo en bases independientes. El cierre pasó de S/ 195 a S/ 55 y volvió a S/ 195. Las tres tablas coincidieron en ambos sentidos y Caja pudo consultar las cuatro ventas sin permiso de borrado.


## 5. Reapertura de caja tras la recuperación

Una base en línea puede conservar los datos y aun así impedir ventas. El [último ensayo](evidencias/Nova_94155691e5.txt) verifica el procedimiento y el acceso con el usuario de caja sobre la base restaurada. Las horas y los LSN cambian en cada ejecución. Los valores de las secciones 2 y 4 corresponden al registro original.

| Prueba | Resultado observado | Interpretación |
|---|---|---|
| Solicitar 95 cuadernos con 94 disponibles | Error 51001, sin venta 105 | El procedimiento mantiene la regla de inventario. |
| Registrar una unidad como Prueba | 5 ventas por S/ 207,50 y 93 cuadernos | Caja puede operar con el permiso de ejecución. |
| Revertir la transacción de ensayo | 4 ventas por S/ 195 y 94 cuadernos | La prueba deja intacto el cierre recuperado. |

Si falla una comprobación, se suspende la reapertura. Se revisan el punto de corte, los archivos aplicados y los permisos antes de repetir el ensayo en otra base.
