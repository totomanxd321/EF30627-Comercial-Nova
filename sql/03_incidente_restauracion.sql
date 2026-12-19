IF DB_NAME()<>'LABNOVA' OR (SELECT COUNT(*) FROM dbo.Venta)<>4 THROW 51005,'Entorno incorrecto',1;
-- Separar las confirmaciones para que el corte sea reproducible.
WAITFOR DELAY '00:00:01';
SELECT GETDATE() AS instante INTO #corte;
WAITFOR DELAY '00:00:01';
SELECT CONVERT(varchar(23),instante,121) corte_seguro,
       CONVERT(varchar(23),GETDATE(),121) inicio_error FROM #corte;
BEGIN TRANSACTION ErrorCaja;
 DELETE dbo.Venta WHERE cliente=2;
COMMIT;
SELECT 'INCIDENTE' etapa,COUNT(*) ventas,SUM(importe) soles FROM dbo.Resumen;
IF (SELECT COUNT(*) FROM dbo.Venta)<>2 THROW 51006,'Incidente inesperado',1;
BACKUP LOG [LABNOVA] TO DISK=N'CARPETA\registro2.trn' WITH CHECKSUM;
USE master;
SELECT type tipo,first_lsn,last_lsn,database_backup_lsn base_lsn,has_backup_checksums checksum_ok
 FROM msdb.dbo.backupset WHERE database_name='LABNOVA' ORDER BY backup_set_id;
IF (SELECT COUNT(DISTINCT differential_base_lsn) FROM msdb.dbo.backupset
    WHERE database_name='LABNOVA' AND type='I')<>1
 THROW 51010,'Las diferenciales no comparten base',1;
SELECT backup_set_id, differential_base_lsn FROM msdb.dbo.backupset
 WHERE database_name='LABNOVA' AND type='I' ORDER BY backup_set_id;
RESTORE VERIFYONLY FROM DISK=N'CARPETA\previa.bak' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK=N'CARPETA\base.bak' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK=N'CARPETA\cambios.bak' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK=N'CARPETA\registro1.trn' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK=N'CARPETA\registro2.trn' WITH CHECKSUM;
SELECT '5 archivos verificados' verificacion;
GO
IF DB_ID('LABNOVA_Rec') IS NOT NULL THROW 51011,'El destino ya existe',1;
DECLARE @hasta datetime=(SELECT instante FROM #corte);
RESTORE DATABASE [LABNOVA_Rec] FROM DISK=N'CARPETA\base.bak'
 WITH MOVE 'LABNOVA' TO N'CARPETA\rec.mdf', MOVE 'LABNOVA_log' TO N'CARPETA\rec.ldf',NORECOVERY,CHECKSUM;
RESTORE DATABASE [LABNOVA_Rec] FROM DISK=N'CARPETA\cambios.bak' WITH NORECOVERY,CHECKSUM;
RESTORE LOG [LABNOVA_Rec] FROM DISK=N'CARPETA\registro1.trn' WITH STOPAT=@hasta,NORECOVERY,CHECKSUM;
RESTORE LOG [LABNOVA_Rec] FROM DISK=N'CARPETA\registro2.trn' WITH STOPAT=@hasta,RECOVERY,CHECKSUM;
GO

