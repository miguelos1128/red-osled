# Respaldo automático de la base de datos

Guarda la base en `C:\RespaldosBD` todos los días y conserva los últimos 30 días.
Estos pasos se hacen **en el equipo servidor**.

En todos los comandos cambia `NOMBRE_BD` por el nombre real de la base. Está en
el archivo `.env` del servidor, en `DB_NAME`.

## 1. Crear el usuario de MySQL

Este usuario solo puede leer. Ejecútalo como `root`, con una contraseña nueva:

```sql
CREATE USER 'respaldo'@'localhost' IDENTIFIED BY 'CONTRASEÑA_NUEVA';
GRANT SELECT, SHOW VIEW, TRIGGER, EVENT ON NOMBRE_BD.* TO 'respaldo'@'localhost';
GRANT SHOW_ROUTINE ON *.* TO 'respaldo'@'localhost';
```

## 2. Preparar la carpeta

Abre **PowerShell** en la carpeta del proyecto y ejecuta:

```powershell
New-Item -ItemType Directory -Force C:\RespaldosBD
Copy-Item scripts\respaldo\respaldar-bd.ps1 C:\RespaldosBD\
notepad C:\RespaldosBD\mysql-respaldo.cnf
```

En el Bloc de notas escribe esto y guarda. La contraseña va entre comillas:

```ini
[client]
host=localhost
user=respaldo
password="CONTRASEÑA_NUEVA"
```

Permite que solo tu usuario y Windows puedan abrir la carpeta, porque contiene la
contraseña y los datos de los clientes:

```powershell
icacls C:\RespaldosBD /inheritance:r /grant:r "${env:USERNAME}:(OI)(CI)F" "*S-1-5-18:(OI)(CI)F" "*S-1-5-32-544:(OI)(CI)F"
```

## 3. Hacer el primer respaldo

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\RespaldosBD\respaldar-bd.ps1 -BaseDatos NOMBRE_BD
```

Debe terminar con una línea `OK:` que indica el archivo y el número de tablas.

## 4. Comprobar que se puede restaurar

Un respaldo que nunca se ha restaurado no es seguro. Se restaura en una base
aparte, **nunca encima de la real**:

```powershell
$mysql = (Get-ChildItem 'C:\Program Files\MySQL\*\bin\mysql.exe' | Select-Object -First 1).FullName
& $mysql -u root -p
```

Dentro de MySQL (usa `/` en la ruta y el nombre del archivo del paso 3):

```sql
CREATE DATABASE prueba_restauracion;
USE prueba_restauracion;
SOURCE C:/RespaldosBD/NOMBRE_DEL_ARCHIVO.sql
SELECT COUNT(*) FROM prueba_restauracion.clientes;
SELECT COUNT(*) FROM NOMBRE_BD.clientes;
SELECT COUNT(*), SUM(monto) FROM prueba_restauracion.pagos;
SELECT COUNT(*), SUM(monto) FROM NOMBRE_BD.pagos;
```

Los números deben coincidir si nadie registró algo después del respaldo. Al
terminar, borra **solo** la base de prueba:

```sql
DROP DATABASE prueba_restauracion;
```

Repite esta prueba una vez al mes.

## 5. Programar la tarea diaria

Abre PowerShell **como administrador** con tu usuario de siempre:

```powershell
$accion = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\RespaldosBD\respaldar-bd.ps1 -BaseDatos NOMBRE_BD'
$hora = New-ScheduledTaskTrigger -Daily -At '22:00'
$opciones = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
$usuario = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType S4U
Register-ScheduledTask -TaskName 'Respaldo BD' -Action $accion -Trigger $hora -Settings $opciones -Principal $usuario
```

Si el equipo estaba apagado a esa hora, el respaldo se hace al encenderlo. Pruébala:

```powershell
Start-ScheduledTask -TaskName 'Respaldo BD'
Start-Sleep 10
Get-Content C:\RespaldosBD\respaldo.log -Tail 3
```

## 6. Guardar una copia fuera del equipo

Si falla el disco, también se pierden los respaldos de `C:`. Agrega al final del
`-Argument` del paso 5 una carpeta de una USB o de tu nube **personal**:

```text
-CopiaExterna 'E:\RespaldosBD'
```

La carpeta debe existir. Para cambiar una tarea ya creada, ejecuta otra vez el
paso 5 con `-Force` al final de `Register-ScheduledTask`.

Contiene datos de clientes: no la guardes en la nube de tu trabajo ni en GitHub.

## Revisión

Una vez por semana mira `C:\RespaldosBD\respaldo.log`. La última línea debe ser
de hoy o de ayer y decir `OK`.

## Recuperar la base real

1. Detén el sistema.
2. Haz un respaldo del estado actual, aunque esté dañado.
3. Restaura el archivo en una base **nueva**, como en el paso 4.
4. Comprueba los datos.
5. Cambia `DB_NAME` en el `.env` para usar la base nueva, da permisos sobre ella al
   usuario de la aplicación e inicia el sistema.

Así la base anterior queda intacta por si hace falta.
