# MindConnect - Aplicación de Psicología

Aplicación Flutter para conectar pacientes con psicólogos profesionales.

## 🎨 Características

- ✅ Pantalla de bienvenida con información de la plataforma
- ✅ Selección de tipo de cuenta (Paciente/Psicólogo)
- ✅ Inicio de sesión para ambos tipos de usuario
- ✅ Registro completo con validación
- ✅ Subida de documentos de acreditación para psicólogos
- ✅ Integración completa con backend Flask
- ✅ Diseño moderno y atractivo

## 🚀 Configuración

### 1. Instalar dependencias

```bash
flutter pub get
```

### 2. Configurar Backend

Edita el archivo `lib/services/api_service.dart` y cambia la URL base según tu configuración:

```dart
static const String baseUrl = 'http://TU_IP:5000/api';
```

**Importante:**
- Si usas el emulador de Android, usa: `http://10.0.2.2:5000/api`
- Si usas un dispositivo físico, usa tu IP local: `http://192.168.1.XXX:5000/api`
- Para iOS simulator: `http://localhost:5000/api`

### 3. Ejecutar la aplicación

```bash
flutter run
```

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                 # Punto de entrada
├── config/
│   └── app_config.dart      # Configuración de URLs
├── models/
│   ├── user.dart            # Modelo de usuario
│   └── psicologo.dart       # Modelo de psicólogo
├── providers/
│   └── auth_provider.dart   # Provider de autenticación
├── services/
│   └── api_service.dart     # Servicio de API (conexión con Flask)
├── screens/
│   ├── welcome_screen.dart  # Pantalla de bienvenida
│   ├── account_type_screen.dart  # Selección de tipo de cuenta
│   ├── login_screen.dart    # Inicio de sesión
│   └── register_screen.dart # Registro
└── widgets/
    └── (widgets reutilizables)
```

## 🔌 Endpoints del Backend

La aplicación espera los siguientes endpoints en el backend Flask:

### Autenticación

- `POST /api/paciente/login` - Login de paciente
  ```json
  {
    "email": "string",
    "password": "string"
  }
  ```

- `POST /api/psicologo/login` - Login de psicólogo
  ```json
  {
    "email": "string",
    "password": "string"
  }
  ```

### Registro

- `POST /api/paciente/registro` - Registro de paciente
  ```json
  {
    "nombre_completo": "string",
    "email": "string",
    "password": "string"
  }
  ```

- `POST /api/psicologo/registro` - Registro de psicólogo
  ```json
  {
    "nombre_completo": "string",
    "email": "string",
    "password": "string",
    "numero_licencia": "string",
    "institucion": "string",
    "especialidades": "string",
    "documento_acreditacion": "base64_string (opcional)"
  }
  ```

### Perfil

- `GET /api/paciente/perfil` - Obtener perfil de paciente (requiere token)
- `GET /api/psicologo/perfil` - Obtener perfil de psicólogo (requiere token)

### Psicólogos

- `GET /api/psicologos` - Listar psicólogos disponibles

### Citas

- `POST /api/citas/solicitar` - Solicitar una cita
  ```json
  {
    "psicologo_id": "string",
    "fecha": "string",
    "hora": "string",
    "modalidad": "chat | videollamada"
  }
  ```

- `GET /api/paciente/citas` - Obtener citas del paciente (requiere token)
- `GET /api/psicologo/citas` - Obtener citas del psicólogo (requiere token)

## 🎨 Colores del Tema

- **Primario:** `#1E5EFF` (Azul)
- **Fondo:** `#F5F7FA` (Gris claro)
- **Texto principal:** `#1E293B` (Gris oscuro)
- **Texto secundario:** `#64748B` (Gris medio)
- **Inputs:** `#F1F5F9` (Gris muy claro)

## 📱 Pantallas Implementadas

1. **Welcome Screen** - Pantalla inicial con características de la plataforma
2. **Account Type Screen** - Selección entre Paciente o Psicólogo
3. **Login Screen** - Inicio de sesión con validación
4. **Register Screen** - Registro completo con todos los campos

## 🔐 Autenticación

La aplicación utiliza:
- **Provider** para el manejo de estado
- **SharedPreferences** para persistir el token
- **JWT** (espera token del backend)

## 📝 Próximos pasos

Para completar la aplicación, necesitarás implementar:

1. Pantalla principal (Home) para pacientes
2. Pantalla principal (Home) para psicólogos
3. Lista de psicólogos disponibles
4. Sistema de citas
5. Chat en tiempo real
6. Videollamadas
7. Panel de perfil
8. Historial de citas

## 🛠️ Tecnologías

- Flutter 3.x
- Provider (State Management)
- HTTP (Llamadas a API)
- SharedPreferences (Almacenamiento local)
- Google Fonts
- File Picker (Subida de documentos)

## 📧 Contacto

Para más información sobre el proyecto, consulta la documentación del backend Flask.
