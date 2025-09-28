-- Autamedica Healthcare Platform - Row Level Security Policies
-- Migration 002: RLS policies for HIPAA compliance

-- Enable RLS on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.company_admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medical_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lab_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prescriptions ENABLE ROW LEVEL SECURITY;

-- Helper function to get user role
CREATE OR REPLACE FUNCTION get_user_role(user_id UUID)
RETURNS user_role AS $$
BEGIN
    RETURN (SELECT role FROM public.users WHERE id = user_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Helper function to check if user is patient owner
CREATE OR REPLACE FUNCTION is_patient_owner(patient_user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN (SELECT p.user_id = auth.uid() FROM public.patients p WHERE p.user_id = patient_user_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Helper function to check if user is doctor for patient
CREATE OR REPLACE FUNCTION is_doctor_for_patient(patient_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.appointments a
        JOIN public.doctors d ON d.id = a.doctor_id
        WHERE a.patient_id = patient_id
        AND d.user_id = auth.uid()
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Users table policies
CREATE POLICY "Users can view their own profile" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON public.users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Platform admins can view all users" ON public.users
    FOR SELECT USING (get_user_role(auth.uid()) = 'platform_admin');

CREATE POLICY "Platform admins can update any user" ON public.users
    FOR UPDATE USING (get_user_role(auth.uid()) = 'platform_admin');

CREATE POLICY "Doctors can view patient users in their appointments" ON public.users
    FOR SELECT USING (
        role = 'patient' AND EXISTS (
            SELECT 1 FROM public.appointments a
            JOIN public.patients p ON p.id = a.patient_id
            JOIN public.doctors d ON d.id = a.doctor_id
            WHERE p.user_id = users.id AND d.user_id = auth.uid()
        )
    );

-- Patients table policies
CREATE POLICY "Patients can view their own data" ON public.patients
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Patients can update their own data" ON public.patients
    FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "Doctors can view their patients" ON public.patients
    FOR SELECT USING (is_doctor_for_patient(id));

CREATE POLICY "Platform admins can view all patients" ON public.patients
    FOR SELECT USING (get_user_role(auth.uid()) = 'platform_admin');

CREATE POLICY "Platform admins can update any patient" ON public.patients
    FOR UPDATE USING (get_user_role(auth.uid()) = 'platform_admin');

-- Doctors table policies
CREATE POLICY "Doctors can view their own profile" ON public.doctors
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Doctors can update their own profile" ON public.doctors
    FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "Anyone can view verified doctor basic info" ON public.doctors
    FOR SELECT USING (is_verified = true);

CREATE POLICY "Platform admins can view all doctors" ON public.doctors
    FOR SELECT USING (get_user_role(auth.uid()) = 'platform_admin');

CREATE POLICY "Platform admins can update any doctor" ON public.doctors
    FOR UPDATE USING (get_user_role(auth.uid()) = 'platform_admin');

-- Companies table policies
CREATE POLICY "Company admins can view their company" ON public.companies
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.company_admins ca
            WHERE ca.company_id = companies.id AND ca.user_id = auth.uid()
        )
    );

CREATE POLICY "Company admins can update their company" ON public.companies
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.company_admins ca
            WHERE ca.company_id = companies.id
            AND ca.user_id = auth.uid()
            AND 'write' = ANY(ca.permissions)
        )
    );

CREATE POLICY "Platform admins can view all companies" ON public.companies
    FOR SELECT USING (get_user_role(auth.uid()) = 'platform_admin');

CREATE POLICY "Platform admins can update any company" ON public.companies
    FOR UPDATE USING (get_user_role(auth.uid()) = 'platform_admin');

-- Company admins table policies
CREATE POLICY "Company admins can view their own admin record" ON public.company_admins
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Platform admins can manage company admins" ON public.company_admins
    FOR ALL USING (get_user_role(auth.uid()) = 'platform_admin');

-- Appointments table policies
CREATE POLICY "Patients can view their appointments" ON public.appointments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.patients p
            WHERE p.id = appointments.patient_id AND p.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can view their appointments" ON public.appointments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = appointments.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Patients can create appointments" ON public.appointments
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.patients p
            WHERE p.id = appointments.patient_id AND p.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can update their appointments" ON public.appointments
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = appointments.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Platform admins can manage all appointments" ON public.appointments
    FOR ALL USING (get_user_role(auth.uid()) = 'platform_admin');

-- Medical history policies
CREATE POLICY "Patients can view their medical history" ON public.medical_history
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.patients p
            WHERE p.id = medical_history.patient_id AND p.user_id = auth.uid()
        ) AND is_visible_to_patient = true
    );

CREATE POLICY "Doctors can view their patients' medical history" ON public.medical_history
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = medical_history.doctor_id AND d.user_id = auth.uid()
        ) OR is_doctor_for_patient(medical_history.patient_id)
    );

CREATE POLICY "Doctors can create medical history entries" ON public.medical_history
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = medical_history.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can update their medical history entries" ON public.medical_history
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = medical_history.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Platform admins can manage all medical history" ON public.medical_history
    FOR ALL USING (get_user_role(auth.uid()) = 'platform_admin');

-- Lab results policies
CREATE POLICY "Patients can view their lab results" ON public.lab_results
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.patients p
            WHERE p.id = lab_results.patient_id AND p.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can view their patients' lab results" ON public.lab_results
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = lab_results.doctor_id AND d.user_id = auth.uid()
        ) OR is_doctor_for_patient(lab_results.patient_id)
    );

CREATE POLICY "Doctors can create lab results" ON public.lab_results
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = lab_results.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can update their lab results" ON public.lab_results
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = lab_results.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Platform admins can manage all lab results" ON public.lab_results
    FOR ALL USING (get_user_role(auth.uid()) = 'platform_admin');

-- Prescriptions policies
CREATE POLICY "Patients can view their prescriptions" ON public.prescriptions
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.patients p
            WHERE p.id = prescriptions.patient_id AND p.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can view their prescriptions" ON public.prescriptions
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = prescriptions.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can create prescriptions" ON public.prescriptions
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = prescriptions.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Doctors can update their prescriptions" ON public.prescriptions
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = prescriptions.doctor_id AND d.user_id = auth.uid()
        )
    );

CREATE POLICY "Platform admins can manage all prescriptions" ON public.prescriptions
    FOR ALL USING (get_user_role(auth.uid()) = 'platform_admin');