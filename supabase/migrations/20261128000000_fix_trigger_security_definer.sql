ALTER FUNCTION public.sync_seller_customer_map() SECURITY DEFINER SET search_path = public;
ALTER FUNCTION public.apply_sale_to_inventory_and_bill() SECURITY DEFINER SET search_path = public;
ALTER FUNCTION public.apply_collection_to_bill() SECURITY DEFINER SET search_path = public;
ALTER FUNCTION public.attach_collection_bill() SECURITY DEFINER SET search_path = public;
ALTER FUNCTION public.apply_assignment_to_stock() SECURITY DEFINER SET search_path = public;
