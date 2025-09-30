# 🚀 Guía de Deployment - Google Meet Clone en Ubuntu 20.04

Esta guía te ayudará a desplegar tu aplicación Google Meet Clone en un servidor Ubuntu 20.04 con Nginx, Supervisor, y SSL.

## 📋 Pre-requisitos

### En tu servidor Ubuntu 20.04:
- ✅ Nginx instalado y configurado
- ✅ Certbot para certificados SSL
- ✅ Supervisor como gestor de procesos
- ✅ Subdominio configurado y apuntando al servidor
- ✅ Node.js 18+ instalado
- ✅ Git instalado

### Verificaciones iniciales:
```bash
# Verificar instalaciones
nginx -v
supervisord -v
node -v
npm -v
git --version
certbot --version
```

## 🏗️ Paso 1: Preparación del servidor

### 1.1 Crear usuario para la aplicación (opcional pero recomendado)
```bash
sudo adduser meetapp
sudo usermod -aG sudo meetapp
sudo su - meetapp
```

### 1.2 Crear directorios necesarios
```bash
sudo mkdir -p /var/www/meet-clone
sudo mkdir -p /var/log/supervisor
sudo chown -R $USER:$USER /var/www/meet-clone
```

### 1.3 Configurar firewall
```bash
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable
```

## 📦 Paso 2: Clonar y configurar la aplicación

### 2.1 Clonar el repositorio
```bash
cd /var/www/meet-clone
git clone https://github.com/tu-usuario/meet-clone.git .
```

### 2.2 Configurar variables de entorno
```bash
# Editar el archivo .env.production con tu dominio real
nano .env.production

# Contenido:
NODE_ENV=production
PORT=3000
NEXT_PUBLIC_APP_URL=https://tu-subdominio.tudominio.com
GENERATE_SOURCEMAP=false
```

### 2.3 Instalar dependencias y crear build
```bash
npm ci
npm run build
```

## ⚙️ Paso 3: Configurar Supervisor

### 3.1 Copiar configuración de Supervisor
```bash
sudo cp meet-clone.conf /etc/supervisor/conf.d/
```

### 3.2 Actualizar configuración de Supervisor
```bash
sudo supervisorctl reread
sudo supervisorctl update
```

### 3.3 Iniciar el servicio
```bash
sudo supervisorctl start meet-clone
sudo supervisorctl status meet-clone
```

## 🌐 Paso 4: Configurar Nginx

### 4.1 Copiar configuración de Nginx
```bash
sudo cp nginx-meet-clone.conf /etc/nginx/sites-available/meet-clone
```

### 4.2 Editar configuración con tu dominio
```bash
sudo nano /etc/nginx/sites-available/meet-clone
# Reemplazar 'tu-subdominio.tudominio.com' con tu dominio real
```

### 4.3 Habilitar el sitio
```bash
sudo ln -s /etc/nginx/sites-available/meet-clone /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

## 🔒 Paso 5: Configurar SSL con Certbot

### 5.1 Obtener certificado SSL
```bash
sudo certbot --nginx -d tu-subdominio.tudominio.com
```

### 5.2 Verificar renovación automática
```bash
sudo certbot renew --dry-run
```

## 🚀 Paso 6: Deployment automatizado

### 6.1 Hacer ejecutable el script de deployment
```bash
chmod +x deploy.sh
```

### 6.2 Editar script con tu información
```bash
nano deploy.sh
# Actualizar REPO_URL con tu repositorio real
```

### 6.3 Ejecutar deployment
```bash
./deploy.sh
```

## 🔧 Comandos útiles para gestión

### Supervisor
```bash
# Ver estado de todos los servicios
sudo supervisorctl status

# Reiniciar la aplicación
sudo supervisorctl restart meet-clone

# Ver logs en tiempo real
sudo supervisorctl tail -f meet-clone

# Parar/iniciar la aplicación
sudo supervisorctl stop meet-clone
sudo supervisorctl start meet-clone
```

### Nginx
```bash
# Verificar configuración
sudo nginx -t

# Recargar configuración
sudo systemctl reload nginx

# Ver logs
sudo tail -f /var/log/nginx/meet-clone.access.log
sudo tail -f /var/log/nginx/meet-clone.error.log
```

### Monitoreo de la aplicación
```bash
# Ver procesos de Node.js
ps aux | grep node

# Verificar puertos en uso
sudo netstat -tlnp | grep :3000

# Monitorear recursos del sistema
htop
```

## 🐛 Solución de problemas comunes

### La aplicación no inicia
1. Verificar logs de Supervisor: `sudo supervisorctl tail meet-clone`
2. Verificar que Node.js esté instalado correctamente
3. Verificar permisos del directorio de la aplicación
4. Verificar que el puerto 3000 no esté ocupado

### WebSockets no funcionan
1. Verificar configuración de Nginx para Socket.IO
2. Verificar que no haya firewall bloqueando conexiones
3. Comprobar logs de la aplicación para errores de Socket.IO

### Problemas de SSL
1. Verificar que el dominio apunte correctamente al servidor
2. Renovar certificado: `sudo certbot renew`
3. Verificar configuración de Nginx: `sudo nginx -t`

### Errores de permisos
```bash
# Corregir permisos de la aplicación
sudo chown -R $USER:$USER /var/www/meet-clone
chmod -R 755 /var/www/meet-clone
```

## 📊 Monitoreo y mantenimiento

### 1. Configurar logrotate
```bash
sudo nano /etc/logrotate.d/meet-clone
```

Contenido:
```
/var/log/supervisor/meet-clone*.log {
    daily
    missingok
    rotate 52
    compress
    delaycompress
    notifempty
    create 644 www-data www-data
    postrotate
        supervisorctl restart meet-clone
    endscript
}
```

### 2. Backup automático
```bash
# Crear script de backup
cat > /home/$USER/backup-meet-clone.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="/home/$USER/backups"
DATE=$(date +%Y%m%d_%H%M%S)
APP_DIR="/var/www/meet-clone"

mkdir -p $BACKUP_DIR
tar -czf $BACKUP_DIR/meet-clone_$DATE.tar.gz -C $APP_DIR .
find $BACKUP_DIR -name "meet-clone_*.tar.gz" -mtime +7 -delete
EOF

chmod +x /home/$USER/backup-meet-clone.sh

# Agregar a crontab para backup diario
(crontab -l 2>/dev/null; echo "0 2 * * * /home/$USER/backup-meet-clone.sh") | crontab -
```

### 3. Monitoreo de salud
```bash
# Script de verificación
cat > /home/$USER/check-meet-clone.sh << 'EOF'
#!/bin/bash
URL="https://tu-subdominio.tudominio.com/health"
if ! curl -f $URL > /dev/null 2>&1; then
    echo "⚠️ La aplicación no responde - $(date)"
    sudo supervisorctl restart meet-clone
fi
EOF

chmod +x /home/$USER/check-meet-clone.sh

# Verificación cada 5 minutos
(crontab -l 2>/dev/null; echo "*/5 * * * * /home/$USER/check-meet-clone.sh") | crontab -
```

## ✅ Verificación final

1. **Acceder a tu aplicación**: `https://tu-subdominio.tudominio.com`
2. **Verificar WebSockets**: Crear una sala y probar conexión
3. **Verificar SSL**: El sitio debe mostrar el candado de seguridad
4. **Verificar logs**: No debe haber errores críticos

## 📞 Contacto y soporte

Si encuentras problemas durante el deployment:

1. Revisa los logs de cada servicio
2. Verifica que todos los puertos estén abiertos
3. Confirma que el DNS esté propagado correctamente
4. Asegúrate de que todas las dependencias estén instaladas

¡Tu aplicación Google Meet Clone debería estar funcionando correctamente! 🎉