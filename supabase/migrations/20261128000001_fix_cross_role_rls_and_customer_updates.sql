ALTER FUNCTION public.is_admin() SET search_path = public;
ALTER FUNCTION public.get_my_seller_id() SET search_path = public;
ALTER FUNCTION public.get_my_customer_id() SET search_path = public;
ALTER FUNCTION public.get_my_role() SET search_path = public;

CREATE OR REPLACE FUNCTION public.can_seller_read_profile(target_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.customers c
    WHERE c.user_id = target_user_id
      AND (
        c.seller_id = public.get_my_seller_id()
        OR EXISTS (
          SELECT 1
          FROM public.delivery_routes r
          WHERE r.id = c.route_id
            AND r.seller_id = public.get_my_seller_id()
        )
        OR EXISTS (
          SELECT 1
          FROM public.seller_customers sc
          WHERE sc.customer_id = c.id
            AND sc.seller_id = public.get_my_seller_id()
            AND sc.is_active = true
        )
      )
  );
$$;

CREATE OR REPLACE FUNCTION public.can_customer_read_profile(target_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.customers c
    JOIN public.sellers s ON (
      s.id = c.seller_id
      OR EXISTS (
        SELECT 1
        FROM public.delivery_routes r
        WHERE r.id = c.route_id
          AND r.seller_id = s.id
      )
    )
    WHERE c.user_id = auth.uid()
      AND s.user_id = target_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.can_customer_read_seller(target_seller_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.customers c
    WHERE c.user_id = auth.uid()
      AND (
        c.seller_id = target_seller_id
        OR EXISTS (
          SELECT 1
          FROM public.delivery_routes r
          WHERE r.id = c.route_id
            AND r.seller_id = target_seller_id
        )
      )
  );
$$;

CREATE OR REPLACE FUNCTION public.can_customer_read_route(target_route_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.customers c
    WHERE c.user_id = auth.uid()
      AND c.route_id = target_route_id
  );
$$;

REVOKE ALL ON FUNCTION public.can_seller_read_profile(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_seller_read_profile(uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.can_customer_read_profile(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_customer_read_profile(uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.can_customer_read_seller(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_customer_read_seller(uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.can_customer_read_route(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_customer_read_route(uuid) TO authenticated, service_role;

DROP POLICY IF EXISTS profiles_select_seller ON public.profiles;
CREATE POLICY profiles_select_seller ON public.profiles
  FOR SELECT TO authenticated
  USING (public.can_seller_read_profile(id));

DROP POLICY IF EXISTS profiles_select_customer ON public.profiles;
CREATE POLICY profiles_select_customer ON public.profiles
  FOR SELECT TO authenticated
  USING (public.can_customer_read_profile(id));

DROP POLICY IF EXISTS sellers_select_customer ON public.sellers;
CREATE POLICY sellers_select_customer ON public.sellers
  FOR SELECT TO authenticated
  USING (public.can_customer_read_seller(id));

DROP POLICY IF EXISTS delivery_routes_select_customer ON public.delivery_routes;
CREATE POLICY delivery_routes_select_customer ON public.delivery_routes
  FOR SELECT TO authenticated
  USING (public.can_customer_read_route(id));

CREATE OR REPLACE FUNCTION public.guard_customer_self_update()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total numeric;
BEGIN
  IF auth.uid() IS NULL
     OR current_setting('role', true) = 'service_role'
     OR current_user IN ('postgres', 'service_role', 'supabase_admin') THEN
    RETURN NEW;
  END IF;

  IF public.is_admin()
     OR (OLD.seller_id IS NOT NULL AND OLD.seller_id = public.get_my_seller_id()) THEN
    RETURN NEW;
  END IF;

  IF NEW.id IS DISTINCT FROM OLD.id
     OR NEW.user_id IS DISTINCT FROM OLD.user_id
     OR NEW.seller_id IS DISTINCT FROM OLD.seller_id
     OR NEW.route_id IS DISTINCT FROM OLD.route_id
     OR NEW.route_name IS DISTINCT FROM OLD.route_name
     OR NEW.milk_type IS DISTINCT FROM OLD.milk_type
     OR NEW.rate_per_liter IS DISTINCT FROM OLD.rate_per_liter
     OR NEW.delivery_sequence IS DISTINCT FROM OLD.delivery_sequence
     OR NEW.delivery_shift IS DISTINCT FROM OLD.delivery_shift
     OR NEW.status IS DISTINCT FROM OLD.status
     OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
    RAISE EXCEPTION 'Customers can only update daily quantity or address' USING ERRCODE = '42501';
  END IF;

  IF NEW.daily_quantity_liters IS DISTINCT FROM OLD.daily_quantity_liters
     OR NEW.daily_quantity_ml IS DISTINCT FROM OLD.daily_quantity_ml THEN
    IF coalesce(NEW.daily_quantity_liters, -1) < 0
       OR coalesce(NEW.daily_quantity_ml, -1) < 0
       OR coalesce(NEW.daily_quantity_ml, 0) >= 1000 THEN
      RAISE EXCEPTION 'Invalid milk quantity' USING ERRCODE = '22023';
    END IF;
    v_total := coalesce(NEW.daily_quantity_liters, 0) + coalesce(NEW.daily_quantity_ml, 0) / 1000.0;
    IF v_total <= 0 OR v_total > 50 THEN
      RAISE EXCEPTION 'Daily quantity must be between 0 and 50 liters' USING ERRCODE = '22023';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_customer_self_update ON public.customers;
CREATE TRIGGER trg_guard_customer_self_update
  BEFORE UPDATE ON public.customers
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_customer_self_update();

DROP POLICY IF EXISTS customers_update_own ON public.customers;
CREATE POLICY customers_update_own ON public.customers
  FOR UPDATE TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS milk_deliveries_delete_skipped ON public.milk_deliveries;
CREATE POLICY milk_deliveries_delete_skipped ON public.milk_deliveries
  FOR DELETE TO authenticated
  USING ((public.is_admin() OR seller_id = public.get_my_seller_id()) AND status = 'skipped');

CREATE OR REPLACE FUNCTION public.apply_sale_to_inventory_and_bill()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
declare
  sold_ml numeric;
  current_ml numeric;
  updated_ml numeric;
  sold_liters numeric;
  bill_month_value date;
  v_customer_shift text;
  v_sale_shift text;
begin
  sold_ml := coalesce(new.quantity_liters, 0) * 1000 + coalesce(new.quantity_ml, 0);

  current_ml := (
    coalesce((select assigned_milk_liters from public.sellers where id = new.seller_id), 0) * 1000
    + coalesce((select assigned_milk_ml from public.sellers where id = new.seller_id), 0)
  );

  updated_ml := greatest(current_ml - sold_ml, 0);

  update public.sellers
  set assigned_milk_liters = floor(updated_ml / 1000),
      assigned_milk_ml = mod(updated_ml, 1000)
  where id = new.seller_id;

  v_sale_shift := coalesce(new.shift, 'morning');
  select coalesce(delivery_shift, 'morning')
  into v_customer_shift
  from public.customers
  where id = new.customer_id;

  delete from public.milk_deliveries
  where customer_id = new.customer_id
    and delivery_date = new.sale_date
    and status = 'skipped'
    and (
      shift = v_sale_shift
      or coalesce(v_customer_shift, 'morning') <> 'both'
    );

  insert into public.milk_deliveries (
    seller_id,
    customer_id,
    sale_id,
    delivery_date,
    milk_type,
    quantity_liters,
    quantity_ml,
    rate,
    amount,
    status,
    shift,
    notes
  )
  values (
    new.seller_id,
    new.customer_id,
    new.id,
    new.sale_date,
    new.milk_type,
    new.quantity_liters,
    new.quantity_ml,
    case
      when (coalesce(new.quantity_liters, 0) + coalesce(new.quantity_ml, 0) / 1000) > 0
      then coalesce(new.total_amount, 0) / (coalesce(new.quantity_liters, 0) + coalesce(new.quantity_ml, 0) / 1000)
      else 0
    end,
    coalesce(new.total_amount, 0),
    'delivered',
    v_sale_shift,
    new.notes
  )
  on conflict (sale_id) where (sale_id is not null) do nothing;

  sold_liters := coalesce(new.quantity_liters, 0) + coalesce(new.quantity_ml, 0) / 1000;
  bill_month_value := public.month_start(new.sale_date);

  insert into public.customer_bills (
    customer_id,
    seller_id,
    bill_month,
    total_quantity_liters,
    total_amount,
    paid_amount,
    pending_amount,
    status
  )
  values (
    new.customer_id,
    new.seller_id,
    bill_month_value,
    sold_liters,
    coalesce(new.total_amount, 0),
    0,
    coalesce(new.total_amount, 0),
    'pending'
  )
  on conflict (customer_id, bill_month)
  do update set
    seller_id = excluded.seller_id,
    total_quantity_liters = public.customer_bills.total_quantity_liters + excluded.total_quantity_liters,
    total_amount = public.customer_bills.total_amount + excluded.total_amount,
    pending_amount = greatest((public.customer_bills.total_amount + excluded.total_amount) - public.customer_bills.paid_amount, 0),
    status = case
      when public.customer_bills.paid_amount >= (public.customer_bills.total_amount + excluded.total_amount) then 'paid'
      when public.customer_bills.paid_amount > 0 then 'partial'
      else 'pending'
    end,
    updated_at = now();

  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.request_extra_milk(
  p_milk_type text,
  p_quantity_liters numeric,
  p_quantity_ml numeric,
  p_sale_date date,
  p_shift text,
  p_notes text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_customer public.customers%ROWTYPE;
  v_seller_id uuid;
  v_milk_type text;
  v_shift text;
  v_total_liters numeric;
  v_rate numeric;
  v_total_amount numeric;
  v_ist_today date;
  v_notes text;
  v_sale_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT *
  INTO v_customer
  FROM public.customers
  WHERE user_id = auth.uid()
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Customer profile not found' USING ERRCODE = 'P0002';
  END IF;

  v_milk_type := lower(trim(coalesce(p_milk_type, 'cow')));
  IF v_milk_type NOT IN ('cow', 'buffalo', 'mixed') THEN
    RAISE EXCEPTION 'Invalid milk type' USING ERRCODE = '22023';
  END IF;

  v_shift := lower(trim(coalesce(p_shift, 'morning')));
  IF v_shift NOT IN ('morning', 'evening') THEN
    RAISE EXCEPTION 'Invalid shift' USING ERRCODE = '22023';
  END IF;

  IF coalesce(p_quantity_liters, -1) < 0
     OR coalesce(p_quantity_ml, -1) < 0
     OR coalesce(p_quantity_ml, 0) >= 1000 THEN
    RAISE EXCEPTION 'Invalid quantity' USING ERRCODE = '22023';
  END IF;

  v_total_liters := coalesce(p_quantity_liters, 0) + coalesce(p_quantity_ml, 0) / 1000.0;
  IF v_total_liters <= 0 OR v_total_liters > 20 THEN
    RAISE EXCEPTION 'Extra milk quantity must be between 0 and 20 liters' USING ERRCODE = '22023';
  END IF;

  v_ist_today := (now() AT TIME ZONE 'Asia/Kolkata')::date;
  IF p_sale_date IS NULL OR p_sale_date < v_ist_today OR p_sale_date > (v_ist_today + 7) THEN
    RAISE EXCEPTION 'Delivery date must be within the next 7 days' USING ERRCODE = '22023';
  END IF;

  v_seller_id := v_customer.seller_id;

  IF v_seller_id IS NULL AND v_customer.route_id IS NOT NULL THEN
    SELECT r.seller_id
    INTO v_seller_id
    FROM public.delivery_routes r
    WHERE r.id = v_customer.route_id;
  END IF;

  IF v_seller_id IS NULL THEN
    SELECT s.id
    INTO v_seller_id
    FROM public.sellers s
    WHERE s.status = 'active'
      AND s.route_name = 'Owner Direct'
    ORDER BY s.created_at ASC
    LIMIT 1;
  END IF;

  IF v_seller_id IS NULL THEN
    SELECT s.id
    INTO v_seller_id
    FROM public.sellers s
    JOIN public.profiles p ON p.id = s.user_id
    WHERE s.status = 'active'
      AND p.role = 'admin'
    ORDER BY s.created_at ASC
    LIMIT 1;
  END IF;

  IF v_seller_id IS NULL THEN
    RAISE EXCEPTION 'No delivery partner or owner seller assigned' USING ERRCODE = 'P0002';
  END IF;

  IF lower(trim(coalesce(v_customer.milk_type, ''))) = v_milk_type
     AND coalesce(v_customer.rate_per_liter, 0) > 0 THEN
    v_rate := v_customer.rate_per_liter;
  ELSIF v_milk_type = 'buffalo' THEN
    v_rate := 76;
  ELSIF v_milk_type = 'mixed' THEN
    v_rate := 70;
  ELSE
    v_rate := 68;
  END IF;

  v_total_amount := round(v_total_liters * v_rate, 2);
  v_notes := coalesce(nullif(trim(p_notes), ''), 'Extra Milk Request via Mobile App');
  IF position('Extra Milk Request' IN v_notes) = 0 THEN
    v_notes := 'Extra Milk Request - ' || v_notes;
  END IF;

  INSERT INTO public.milk_sales (
    seller_id,
    customer_id,
    milk_type,
    quantity_liters,
    quantity_ml,
    total_amount,
    sale_date,
    shift,
    notes
  )
  VALUES (
    v_seller_id,
    v_customer.id,
    v_milk_type,
    p_quantity_liters,
    p_quantity_ml,
    v_total_amount,
    p_sale_date,
    v_shift,
    v_notes
  )
  RETURNING id INTO v_sale_id;

  RETURN v_sale_id;
END;
$$;

REVOKE ALL ON FUNCTION public.request_extra_milk(text, numeric, numeric, date, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.request_extra_milk(text, numeric, numeric, date, text, text) TO authenticated, service_role;
