-- PostgreSQL smoke test for the AVEN Supabase migrations.
-- Runs only against a disposable CI database.

INSERT INTO auth.users(id) VALUES
  ('00000000-0000-0000-0000-000000000001'),
  ('00000000-0000-0000-0000-000000000002'),
  ('00000000-0000-0000-0000-000000000003')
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
  VALUES ('samuel@example.test','Samuel','finance_cfo',true,founder_id);

  INSERT INTO public.fm_staff_access(email,staff_name,role,active,added_by)
  VALUES ('samuel-operator@example.test','Samuel Operator','finance_operator',true,founder_id);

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
    VALUES(order_id,'supplier_payment',35,current_date,'Bank transfer',founder_id);
    RAISE EXCEPTION 'Supplier overpayment was unexpectedly accepted';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'Supplier overpayment was unexpectedly accepted' THEN RAISE; END IF;
    IF SQLERRM NOT LIKE 'Supplier payment exceeds%' THEN RAISE; END IF;
  END;

  BEGIN
    UPDATE public.fm_orders SET status='cancelled' WHERE id=order_id;
    RAISE EXCEPTION 'Confirmed order cancellation was unexpectedly accepted';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'Confirmed order cancellation was unexpectedly accepted' THEN RAISE; END IF;
    IF SQLERRM NOT LIKE 'A confirmed order cannot be cancelled directly%' THEN RAISE; END IF;
  END;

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

SET request.jwt.claims = '{"email":"samuel@example.test","sub":"00000000-0000-0000-0000-000000000002"}';
SET ROLE authenticated;

DO $$
DECLARE
  n integer;
  target_order_id uuid;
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

  INSERT INTO public.fm_contacts(name,kind) VALUES('CI CFO Contact','Person');
  UPDATE public.fm_contacts SET name='CI CFO Contact Edited' WHERE name='CI CFO Contact';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'CFO must be able to edit contacts'; END IF;
  DELETE FROM public.fm_contacts WHERE name='CI CFO Contact Edited';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'CFO must be able to delete contacts'; END IF;

  INSERT INTO public.fm_entries(label,entry_type,amount,cash_direction,balance_type,balance_direction,created_by)
    VALUES('CI CFO Entry','income',5,'in','none','none','00000000-0000-0000-0000-000000000002');
  UPDATE public.fm_entries SET amount=6 WHERE label='CI CFO Entry';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'CFO must be able to edit ledger entries'; END IF;
  DELETE FROM public.fm_entries WHERE label='CI CFO Entry';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'CFO must be able to delete ledger entries'; END IF;

  SELECT id INTO target_order_id FROM public.fm_orders WHERE order_no='CI-AVEN-001';
  UPDATE public.fm_orders SET status='delivered' WHERE id=target_order_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'CFO must be able to update orders'; END IF;
  UPDATE public.fm_order_items SET unit_price=101 WHERE order_id=(SELECT id FROM public.fm_orders WHERE order_no='CI-AVEN-001');
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'CFO must be able to update order items'; END IF;
  UPDATE public.fm_order_payments SET notes='CFO edit verified' WHERE fm_order_payments.order_id=target_order_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 2 THEN RAISE EXCEPTION 'CFO must be able to update order payments'; END IF;

  BEGIN
    INSERT INTO public.fm_staff_access(email,staff_name,role,active)
    VALUES('cfo-added-user@example.test','CFO Added User','finance_viewer',true);
    RAISE EXCEPTION 'CFO unexpectedly managed staff access';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;
END $$;

RESET ROLE;

-- Verify an authorised finance operator can add records but cannot alter existing data or manage staff.
SET request.jwt.claims = '{"email":"samuel-operator@example.test","sub":"00000000-0000-0000-0000-000000000003"}';
SET ROLE authenticated;

DO $op$
DECLARE
  operator_id uuid := '00000000-0000-0000-0000-000000000003';
  customer_id uuid;
  supplier_id uuid;
  order_id uuid;
  n integer;
BEGIN
  INSERT INTO public.fm_contacts(name,kind) VALUES ('CI Operator Customer','Company / Client') RETURNING id INTO customer_id;
  INSERT INTO public.fm_contacts(name,kind) VALUES ('CI Operator Supplier','Supplier') RETURNING id INTO supplier_id;
  INSERT INTO public.fm_entries(label,entry_type,amount,cash_direction,balance_type,balance_direction,created_by)
    VALUES ('CI Operator Income','income',50,'in','none','none',operator_id);
  INSERT INTO public.fm_orders(order_no,customer_id,supplier_id,status,total_amount,supplier_cost,created_by)
    VALUES ('CI-OPERATOR-001',customer_id,supplier_id,'confirmed',100,40,operator_id) RETURNING id INTO order_id;
  INSERT INTO public.fm_order_items(order_id,description,quantity,unit_price,unit_cost)
    VALUES(order_id,'CI Operator T-shirt',1,100,40);
  INSERT INTO public.fm_order_payments(order_id,payment_type,amount,payment_date,method,created_by)
    VALUES(order_id,'customer_receipt',20,current_date,'UPI',operator_id);
  UPDATE public.fm_contacts SET name='CI Operator Customer Edited' WHERE id=customer_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'Finance operator unexpectedly updated a contact'; END IF;
  UPDATE public.fm_entries SET label='CI Operator Income Edited' WHERE label='CI Operator Income';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'Finance operator unexpectedly edited a ledger entry'; END IF;
  UPDATE public.fm_orders SET status='delivered' WHERE id=order_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'Finance operator unexpectedly updated an order'; END IF;
  BEGIN
    INSERT INTO public.fm_staff_access(email,staff_name,role,active) VALUES('unauthorised@example.test','Unauthorised','finance_viewer',true);
    RAISE EXCEPTION 'Finance operator unexpectedly managed staff access';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'Finance operator unexpectedly managed staff access' THEN RAISE; END IF;
    IF SQLSTATE <> '42501' THEN RAISE; END IF;
  END;
END $op$;

RESET ROLE;
-- Former co-founder access is no longer active.
SET request.jwt.claims = '{"email":"siddhitijare77@gmail.com"}';
SET ROLE authenticated;
DO $former$
BEGIN
  BEGIN
    INSERT INTO public.fm_contacts(name,kind) VALUES('CI Former Founder Write','Person');
    RAISE EXCEPTION 'Former co-founder unexpectedly retains write access';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;
END $former$;

RESET ROLE;

-- Revoke Samuel and verify that his finance-data read access is removed.
SET request.jwt.claims = '{"email":"atharvakale.co@gmail.com"}';
SET ROLE authenticated;
UPDATE public.fm_staff_access SET active=false,updated_at=now()
WHERE email='samuel@example.test';

RESET ROLE;
SET request.jwt.claims = '{"email":"samuel@example.test"}';
SET ROLE authenticated;
DO $$
DECLARE n integer;
BEGIN
  SELECT count(*) INTO n FROM public.fm_entries;
  IF n <> 0 THEN RAISE EXCEPTION 'Revoked employee can still read financial entries'; END IF;
END $$;

RESET ROLE;
