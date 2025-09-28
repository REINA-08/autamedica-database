# Autamedica Database Schema

Esquema de base de datos completo para la plataforma Autamedica Healthcare Platform con Supabase.

## 🏗️ Arquitectura

- **PostgreSQL** como motor de base de datos
- **Row Level Security (RLS)** para compliance HIPAA
- **Supabase Auth** integrado con usuarios
- **Migraciones versionadas** para deployment controlado

## 📊 Esquema de Datos

### Tablas Principales

**👥 Users & Authentication**
- `users` - Perfiles de usuario (extiende auth.users)
- `patients` - Datos específicos de pacientes
- `doctors` - Datos específicos de médicos
- `companies` - Empresas para medicina ocupacional
- `company_admins` - Administradores de empresas

**📅 Medical Operations**
- `appointments` - Citas médicas y videoconsultas
- `medical_history` - Historial médico completo
- `lab_results` - Resultados de laboratorio
- `prescriptions` - Recetas médicas

### Tipos de Datos

```sql
-- Roles de usuario
CREATE TYPE user_role AS ENUM ('patient', 'doctor', 'company_admin', 'platform_admin');

-- Estados de citas
CREATE TYPE appointment_status AS ENUM ('scheduled', 'confirmed', 'in_progress', 'completed', 'cancelled', 'no_show');

-- Tipos de citas
CREATE TYPE appointment_type AS ENUM ('consultation', 'follow_up', 'emergency', 'screening');
```

## 🔐 Seguridad y Compliance

### Row Level Security (RLS)

**Pacientes:**
- ✅ Solo pueden ver sus propios datos
- ✅ Médicos autorizados pueden acceder a datos de sus pacientes
- ✅ Administradores de plataforma tienen acceso global

**Médicos:**
- ✅ Pueden ver sus propios datos y perfiles públicos
- ✅ Acceso a datos de pacientes solo durante citas activas
- ✅ Historial médico limitado por relación médico-paciente

**Empresas:**
- ✅ Administradores solo acceden a datos de su empresa
- ✅ Permisos granulares (read/write)
- ✅ Auditoría de accesos

### Compliance HIPAA

- 🛡️ **Cifrado en tránsito y reposo**
- 🛡️ **Audit trail** completo de accesos
- 🛡️ **Segregación de datos** por RLS
- 🛡️ **Consentimiento informado** para compartir datos
- 🛡️ **Derecho al olvido** implementado

## 🚀 Deployment

### 1. Aplicar Migraciones

```sql
-- En Supabase SQL Editor:

-- Paso 1: Esquema inicial
\i migrations/001_initial_schema.sql

-- Paso 2: Políticas RLS
\i migrations/002_rls_policies.sql

-- Paso 3 (Opcional): Datos de prueba
\i sql-scripts/seed_sample_data.sql
```

### 2. Configurar Auth

```sql
-- Habilitar signup público
UPDATE auth.config
SET signup_enabled = true;

-- Configurar URL de confirmación
UPDATE auth.config
SET site_url = 'https://autamedica.com';

-- Configurar templates de email
-- (Hacer via Supabase Dashboard → Auth → Email Templates)
```

### 3. Variables de Entorno

```bash
# Para todas las apps
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key

# Para server-side (opcional)
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

## 📋 Uso en Aplicaciones

### Configuración Cliente

```typescript
import { createClient } from '@supabase/supabase-js'

const supabase = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
)
```

### Ejemplo de Queries

```typescript
// Obtener citas del paciente
const { data: appointments } = await supabase
  .from('appointments')
  .select(`
    *,
    doctor:doctors(
      user:users(name),
      specialties
    )
  `)
  .eq('patient_id', patientId)
  .order('scheduled_at', { ascending: true })

// Crear nueva cita
const { data, error } = await supabase
  .from('appointments')
  .insert({
    patient_id: patientId,
    doctor_id: doctorId,
    scheduled_at: scheduledTime,
    type: 'consultation',
    reason: reason
  })
```

## 🔄 Migraciones Futuras

### Estructura de Migraciones

```
migrations/
├── 001_initial_schema.sql
├── 002_rls_policies.sql
├── 003_notifications_system.sql (futuro)
├── 004_telemedicine_features.sql (futuro)
└── 005_analytics_tables.sql (futuro)
```

### Próximas Features

- **Sistema de Notificaciones** (real-time)
- **Integración con APIs médicas** externas
- **Analytics y Reportes** avanzados
- **Facturación y Pagos**
- **Historias Clínicas** estructuradas

## 📊 Vistas Útiles

```sql
-- Doctores disponibles (públicos)
SELECT * FROM doctor_public_info;

-- Próximas citas
SELECT * FROM upcoming_appointments;
```

## 🧪 Testing

```sql
-- Verificar RLS
SET ROLE authenticated;
SET request.jwt.claims.sub TO 'user-uuid-here';

-- Probar queries como usuario específico
SELECT * FROM patients; -- Solo debería ver sus datos
```

## 📈 Performance

- **Indexes optimizados** para queries frecuentes
- **Particionado por fecha** (futuro) para historial médico
- **Cache de consultas** via CDN
- **Connection pooling** en Supabase

## 🔗 Integración con Apps

Este esquema está diseñado para integrarse directamente con:

- ✅ **@autamedica/patients** - Portal de pacientes
- ✅ **@autamedica/doctors** - Portal de médicos
- ✅ **@autamedica/companies** - Portal empresarial
- ✅ **@autamedica/admin** - Panel de administración
- ✅ **Signaling Server** - Metadata de videollamadas