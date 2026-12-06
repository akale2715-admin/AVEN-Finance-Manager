-- PostgreSQL smoke test for the AVEN Supabase migrations.
-- Runs only against a disposable CI database.

INSERT INTO auth.users(id) VALUES
  ('00000000-0000-0000-0000-000000000001'),
  ('00000000-0000-0000-0000-000000000002')
ON CONFLICT DO NOTHING;

SET request.jwt.claims = '{"email":"atharvakale.co@gmail.com"}';
SET ROLE authenticated;

DO $$
DECLARE
  founder_id uuid := '00000000-0000-0000-0000-000000000001';
  customer_id uuid;
  supplier_id uuid;
  order_id uuid;
  n integer;
BEGIN
  INSERT INTO public.fm_contacts(name,kind)
  VALUES ('CI Customer','Company / Client')
  RETURNING id INTO customer_id;

  INSERT INTO public.fm_contacts(name,kind)
  VALUES ('CI Supplier','Supplier')
  RETURNING id INTO supplier_id;

  INSERT INTO public.fm_staff_access(email,staff_name,role,active,added_by)
  VALUES ('samuel@example.test','Samuel','finance_viewer',true,founder_id);

  INSERT INTO public.fm_orders(
    order_no,customer_id,supplier_id,order_date,status,total_amount,supplier_cost,created_by
  ) VALUES (
    'CI-AVEN-001',customer_id,supplier_id,current_date,'enquiry',100,40,founder_id
  ) RETURNING id INTO order_id;

  SELECT count(*) INTO n FROM public.fm_entries WHERE reference='CI-AVEN-001';
  IF n <> 0 THEN RAISE EXCEPTION 'Enquiry order must not post ledger entries'; END IF;

  INSERT INTO public.fm_order_items(order_id,description,quantity,unit_price,unit_cost)
  VALUES(order_id,'CI T-shirt',1,100,40);

  UPDATE public.fm_orders SET status='confirmed' WHERE id=order_id;
  SELECT count(*) INTO n FROM public.fm_entries WHERE reference='CI-AVEN-001';
  IF n <> 2 THEN RAISE EXCEPTION 'Confirmed order should post exactly two ledger entries; found %',n; END IF;

  INSERT INTO public.fm_order_payments(order_id,payment_type,amount,payment_date,method,created_by)
  VALUES(order_id,'customer_receipt',25,current_date,'UPI',founder_id);
  SELECT count(*) INTO n FROM public.fm_entries WHERE entry_type='company_receipt' AND label='Customer payment · CI-AVEN-001';
  IF n <> 1 THEN RAISE EXCEPTION 'Customer receipt should post one ledger entry'; END IF;

  INSERT INTO public.fm_order_payments(order_id,payment_type,amount,payment_date,method,created_by)
  VALUES(order_id,'supplier_payment',10,current_date,'Bank transfer',founder_id);

  BEGIN
    INSERT INTO public.fm_order_payments(order_id,payment_type,amount,payment_date,method,created_by)
    VALUES(order_id,'customer_receipt',80,current_date,'UPI',founder_id);
    RAISE EXCEPTION 'Customer overpayment was unexpectedly accepted';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'Customer overpayment was unexpectedly accepted' THEN RAISE; END IF;
    IF SQLERRM NOT LIKE 'Customer receipt exceeds%' THEN RAISE; END IF;
  END;
END $$;

RESET ROLE;

SET request.jwt.claims = '{"email":"samuel@example.test"}';
SET ROLE authenticated;

DO $$
DECLARE
  n integer;
  order_id uuid;
BEGIN
  SELECT count(*) INTO n FROM public.fm_staff_access
    WHERE email='samuel@example.test' AND staff_name='Samuel' AND active=true;
  IF n <> 1 THEN RAISE EXCEPTION 'Samuel must be able to read his own active access record'; END IF;

  SELECT count(*) INTO n FROM public.fm_contacts WHERE name='CI Customer';
  IF n <> 1 THEN RAISE EXCEPTION 'Samuel must be able to read contacts'; END IF;

  SELECT count(*) INTO n FROM public.fm_entries WHERE reference='CI-AVEN-001' OR label LIKE '%CI-AVEN-001%';
  IF n <> 4 THEN RAISE EXCEPTION 'Samuel must be able to read the posted ledger'; END IF;

  SELECT count(*) INTO n FROM public.fm_orders WHERE order_no='CI-AVEN-001';
  IF n <> 1 THEN RAISE EXCEPTION 'Samuel must be able to read orders'; END IF;

  SELECT count(*) INTO n FROM public.fm_order_items i JOIN public.fm_orders o ON o.id=i.order_id WHERE o.order_no='CI-AVEN-001';
  IF n <> 1 THEN RAISE EXCEPTION 'Samuel must be able to read order items'; END IF;

  SELECT count(*) INTO n FROM public.fm_order_payments p JOIN public.fm_orders o ON o.id=p.order_id WHERE o.order_no='CI-AVEN-001';
  IF n <> 2 THEN RAISE EXCEPTION 'Samuel must be able to read order payment history'; END IF;

  BEGIN
    INSERT INTO public.fm_contacts(name,kind) VALUES('CI Employee Write Attempt','Person');
    RAISE EXCEPTION 'Employee contact write was unexpectedly accepted';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'Employee contact write was unexpectedly accepted' THEN RAISE; END IF;
    IF SQLSTATE <> '42501' THEN RAISE; END IF;
  END;

  BEGIN
    INSERT INTO public.fm_entries(label,entry_type,amount,cash_direction,balance_type,balance_direction)
    VALUES('CI Employee Write Attempt','income',1,'in','none','none');
    RAISE EXCEPTION 'Employee ledger write was unexpectedly accepted';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'Employee ledger write was unexpectedly accepted' THEN RAISE; END IF;
    IF SQLSTATE <> '42501' THEN RAISE; END IF;
  END;

  SELECT id INTO order_id FROM public.fm_orders WHERE order_no='CI-AVEN-001';
  UPDATE public.fm_orders SET status='delivered' WHERE id=order_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'Employee order update was unexpectedly accepted'; END IF;
END $$;

RESET ROLE;
