-- ============================================================================
-- TMDS Permissions Rollback Script
-- ============================================================================
-- USE ONLY IF YOU GET LOCKED OUT AFTER RUNNING supabase_permissions.sql.
-- This restores the previous permissive authenticated-only RLS policies
-- ("any signed-in user can do everything") on all 7 app data tables.
-- It does NOT delete profiles or module_permissions data.
-- ============================================================================

BEGIN;

-- Drop granular policies
DROP POLICY IF EXISTS "bookings_select_perm" ON public.bookings;
DROP POLICY IF EXISTS "bookings_insert_perm" ON public.bookings;
DROP POLICY IF EXISTS "bookings_update_perm" ON public.bookings;
DROP POLICY IF EXISTS "bookings_delete_perm" ON public.bookings;

DROP POLICY IF EXISTS "customers_select_perm" ON public.customers;
DROP POLICY IF EXISTS "customers_insert_perm" ON public.customers;
DROP POLICY IF EXISTS "customers_update_perm" ON public.customers;
DROP POLICY IF EXISTS "customers_delete_perm" ON public.customers;

DROP POLICY IF EXISTS "payments_select_perm" ON public.payments;
DROP POLICY IF EXISTS "payments_insert_perm" ON public.payments;
DROP POLICY IF EXISTS "payments_update_perm" ON public.payments;
DROP POLICY IF EXISTS "payments_delete_perm" ON public.payments;

DROP POLICY IF EXISTS "employees_select_perm" ON public.employees;
DROP POLICY IF EXISTS "employees_insert_perm" ON public.employees;
DROP POLICY IF EXISTS "employees_update_perm" ON public.employees;
DROP POLICY IF EXISTS "employees_delete_perm" ON public.employees;

DROP POLICY IF EXISTS "employee_payouts_select_perm" ON public.employee_payouts;
DROP POLICY IF EXISTS "employee_payouts_insert_perm" ON public.employee_payouts;
DROP POLICY IF EXISTS "employee_payouts_update_perm" ON public.employee_payouts;
DROP POLICY IF EXISTS "employee_payouts_delete_perm" ON public.employee_payouts;

DROP POLICY IF EXISTS "materials_select_perm" ON public.materials;
DROP POLICY IF EXISTS "materials_insert_perm" ON public.materials;
DROP POLICY IF EXISTS "materials_update_perm" ON public.materials;
DROP POLICY IF EXISTS "materials_delete_perm" ON public.materials;

DROP POLICY IF EXISTS "master_services_select_perm" ON public.master_services;
DROP POLICY IF EXISTS "master_services_insert_perm" ON public.master_services;
DROP POLICY IF EXISTS "master_services_update_perm" ON public.master_services;
DROP POLICY IF EXISTS "master_services_delete_perm" ON public.master_services;

-- Restore permissive authenticated-only policies
CREATE POLICY "Allow authenticated all customers"
    ON public.customers FOR ALL TO authenticated
    USING (true) WITH CHECK (true);
CREATE POLICY "Allow authenticated all employees"
    ON public.employees FOR ALL TO authenticated
    USING (true) WITH CHECK (true);
CREATE POLICY "Allow authenticated all bookings"
    ON public.bookings FOR ALL TO authenticated
    USING (true) WITH CHECK (true);
CREATE POLICY "Allow authenticated all payments"
    ON public.payments FOR ALL TO authenticated
    USING (true) WITH CHECK (true);
CREATE POLICY "Allow authenticated all materials"
    ON public.materials FOR ALL TO authenticated
    USING (true) WITH CHECK (true);
CREATE POLICY "Allow authenticated all employee payouts"
    ON public.employee_payouts FOR ALL TO authenticated
    USING (true) WITH CHECK (true);
CREATE POLICY "Allow authenticated all master services"
    ON public.master_services FOR ALL TO authenticated
    USING (true) WITH CHECK (true);

COMMIT;
