-- Autamedica Sample Data
-- For development and testing purposes

-- Sample users (note: these would normally be created through Supabase Auth)
-- These are placeholders - actual user IDs come from auth.users

-- Sample doctors
INSERT INTO public.doctors (
    id,
    user_id,
    license_number,
    specialties,
    years_experience,
    consultation_fee,
    education,
    certifications,
    is_verified,
    is_available
) VALUES
(
    uuid_generate_v4(),
    uuid_generate_v4(), -- This would be a real auth.users.id
    'MD-12345-AR',
    ARRAY['Medicina General', 'Medicina Familiar'],
    15,
    150.00,
    ARRAY['Universidad de Buenos Aires - Medicina', 'Residencia Hospital Italiano'],
    ARRAY['Certificación en Medicina Familiar', 'Diplomado en Telemedicina'],
    true,
    true
),
(
    uuid_generate_v4(),
    uuid_generate_v4(),
    'MD-67890-AR',
    ARRAY['Cardiología', 'Medicina Interna'],
    22,
    250.00,
    ARRAY['Universidad Nacional de Córdoba - Medicina', 'Especialización en Cardiología'],
    ARRAY['Certificación European Society of Cardiology', 'Fellow American College of Cardiology'],
    true,
    true
),
(
    uuid_generate_v4(),
    uuid_generate_v4(),
    'MD-11223-AR',
    ARRAY['Pediatría', 'Neonatología'],
    18,
    180.00,
    ARRAY['Universidad Nacional de La Plata - Medicina', 'Residencia Hospital Garrahan'],
    ARRAY['Certificación en Pediatría', 'Especialización en Neonatología'],
    true,
    true
);

-- Sample companies
INSERT INTO public.companies (
    id,
    name,
    tax_id,
    email,
    phone,
    address,
    industry,
    employees_count,
    contact_person_name,
    contact_person_email
) VALUES
(
    uuid_generate_v4(),
    'TechCorp Argentina',
    '30-12345678-9',
    'salud@techcorp.com.ar',
    '+54-11-4567-8900',
    'Av. Corrientes 1234, CABA, Argentina',
    'Tecnología',
    150,
    'Ana María González',
    'ana.gonzalez@techcorp.com.ar'
),
(
    uuid_generate_v4(),
    'Manufactura del Sur SA',
    '30-98765432-1',
    'rrhh@manufactura-sur.com.ar',
    '+54-11-8765-4321',
    'Parque Industrial Sur, Quilmes, Buenos Aires',
    'Manufactura',
    450,
    'Carlos Alberto Rodríguez',
    'carlos.rodriguez@manufactura-sur.com.ar'
),
(
    uuid_generate_v4(),
    'Servicios Financieros Lima',
    '30-55667788-3',
    'bienestar@sf-lima.com.ar',
    '+54-11-5566-7788',
    'Av. Santa Fe 2500, CABA, Argentina',
    'Servicios Financieros',
    80,
    'Laura Patricia Mendoza',
    'laura.mendoza@sf-lima.com.ar'
);

-- Sample appointment types and common reasons
COMMENT ON TYPE appointment_type IS 'Types: consultation (primera vez), follow_up (seguimiento), emergency (urgencia), screening (chequeo preventivo)';

-- Sample medical history categories
COMMENT ON COLUMN public.medical_history.category IS 'Categories: diagnosis, prescription, lab_result, vital_signs, vaccination, procedure, note';

-- Sample metadata examples for medical history
COMMENT ON COLUMN public.medical_history.metadata IS 'Examples:
- vital_signs: {"blood_pressure": "120/80", "heart_rate": 75, "temperature": 36.5}
- lab_result: {"test_type": "blood_count", "values": {"hemoglobin": 14.2, "platelets": 250000}}
- prescription: {"medication": "Lisinopril", "dosage": "10mg", "frequency": "daily"}';

-- Sample lab results metadata
COMMENT ON COLUMN public.lab_results.results IS 'JSON structure for lab results:
{
  "hemoglobin": {"value": 14.2, "unit": "g/dL", "status": "normal"},
  "glucose": {"value": 95, "unit": "mg/dL", "status": "normal"},
  "cholesterol_total": {"value": 180, "unit": "mg/dL", "status": "normal"}
}';

COMMENT ON COLUMN public.lab_results.reference_ranges IS 'JSON structure for reference ranges:
{
  "hemoglobin": {"min": 12.0, "max": 16.0, "unit": "g/dL"},
  "glucose": {"min": 70, "max": 100, "unit": "mg/dL"},
  "cholesterol_total": {"min": 0, "max": 200, "unit": "mg/dL"}
}';

-- Useful views for common queries
CREATE OR REPLACE VIEW public.doctor_public_info AS
SELECT
    d.id,
    u.name as doctor_name,
    d.specialties,
    d.years_experience,
    d.consultation_fee,
    d.languages,
    d.is_available,
    u.avatar_url
FROM public.doctors d
JOIN public.users u ON u.id = d.user_id
WHERE d.is_verified = true AND d.is_available = true;

CREATE OR REPLACE VIEW public.upcoming_appointments AS
SELECT
    a.id,
    a.scheduled_at,
    a.duration_minutes,
    a.status,
    a.type,
    a.reason,
    pu.name as patient_name,
    du.name as doctor_name,
    d.specialties as doctor_specialties
FROM public.appointments a
JOIN public.patients p ON p.id = a.patient_id
JOIN public.users pu ON pu.id = p.user_id
JOIN public.doctors d ON d.id = a.doctor_id
JOIN public.users du ON du.id = d.user_id
WHERE a.scheduled_at > NOW()
AND a.status IN ('scheduled', 'confirmed')
ORDER BY a.scheduled_at ASC;

-- Indexes for the views
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_doctors_verified_available
ON public.doctors(is_verified, is_available) WHERE is_verified = true AND is_available = true;

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_appointments_upcoming
ON public.appointments(scheduled_at, status) WHERE scheduled_at > NOW() AND status IN ('scheduled', 'confirmed');