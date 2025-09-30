#!/bin/bash

# Script de deployment para Google Meet Clone
# Uso: ./deploy.sh

set -e

echo "🚀 Iniciando deployment de Google Meet Clone..."

# Variables
APP_NAME="meet-clone"
APP_DIR="/var/www/meet-clone"
REPO_URL="https://github.com/tu-usuario/meet-clone.git" # Cambia por tu repositorio
NODE_VERSION="18"

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Función para logging
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
    exit 1
}

warning() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

# Verificar que estamos ejecutando como root o con sudo
if [[ $EUID -eq 0 ]]; then
   warning "Este script se está ejecutando como root. Se recomienda usar un usuario con sudo."
fi

# Verificar si Node.js está instalado
if ! command -v node &> /dev/null; then
    error "Node.js no está instalado. Por favor instala Node.js $NODE_VERSION primero."
fi

# Verificar versión de Node.js
NODE_CURRENT_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
if [ "$NODE_CURRENT_VERSION" -lt "$NODE_VERSION" ]; then
    error "Se requiere Node.js $NODE_VERSION o superior. Versión actual: $(node -v)"
fi

log "✅ Node.js $(node -v) encontrado"

# Crear directorio de aplicación si no existe
if [ ! -d "$APP_DIR" ]; then
    log "📁 Creando directorio de aplicación: $APP_DIR"
    sudo mkdir -p $APP_DIR
    sudo chown $USER:$USER $APP_DIR
fi

# Navegar al directorio de la aplicación
cd $APP_DIR

# Si existe un deployment previo, hacer backup
if [ -d ".next" ]; then
    log "📦 Creando backup del deployment anterior"
    sudo mv .next .next.backup.$(date +%Y%m%d_%H%M%S) || true
fi

# Clonar o actualizar repositorio
if [ ! -d ".git" ]; then
    log "📥 Clonando repositorio..."
    git clone $REPO_URL .
else
    log "🔄 Actualizando repositorio..."
    git fetch origin
    git reset --hard origin/main  # o master según tu branch principal
fi

# Instalar dependencias
log "📦 Instalando dependencias..."
npm ci --production=false

# Crear build de producción
log "🏗️  Creando build de producción..."
npm run build

# Verificar que el build se completó exitosamente
if [ ! -d ".next" ]; then
    error "❌ El build falló. No se encontró el directorio .next"
fi

log "✅ Build completado exitosamente"

# Instalar solo dependencias de producción
log "🧹 Limpiando dependencias de desarrollo..."
rm -rf node_modules
npm ci --production

# Configurar permisos
log "🔐 Configurando permisos..."
sudo chown -R $USER:$USER $APP_DIR
find $APP_DIR -type f -exec chmod 644 {} \;
find $APP_DIR -type d -exec chmod 755 {} \;

# Reiniciar el servicio con Supervisor
log "🔄 Reiniciando servicio con Supervisor..."
if command -v supervisorctl &> /dev/null; then
    sudo supervisorctl restart $APP_NAME || warning "No se pudo reiniciar el servicio con Supervisor"
else
    warning "Supervisor no encontrado. Reinicia el servicio manualmente."
fi

# Verificar estado del servicio
sleep 3
if command -v supervisorctl &> /dev/null; then
    sudo supervisorctl status $APP_NAME
fi

log "🎉 ¡Deployment completado exitosamente!"
log "📝 Verifica que la aplicación esté funcionando en tu dominio"

echo ""
echo "📋 Próximos pasos:"
echo "1. Verifica que Nginx esté configurado correctamente"
echo "2. Confirma que el certificado SSL esté activo"
echo "3. Prueba la funcionalidad de WebSockets"
echo "4. Monitorea los logs con: sudo supervisorctl tail -f $APP_NAME"