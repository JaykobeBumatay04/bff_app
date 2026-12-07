


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE SCHEMA IF NOT EXISTS "public";


ALTER SCHEMA "public" OWNER TO "pg_database_owner";


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE OR REPLACE FUNCTION "public"."approve_submission"("p_submission_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_sub record;
  v_est_id uuid;
  v_field record;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Only admins can approve submissions';
  END IF;

  SELECT * INTO v_sub FROM public.submissions WHERE id = p_submission_id AND status = 'pending';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Submission not found or already reviewed';
  END IF;

  -- For new listings, create the establishment
  IF v_sub.type = 'new_listing' THEN
    INSERT INTO public.establishments (name, type, address, hours, contact, price_range)
    VALUES (
      COALESCE(v_sub.place_name, 'Unnamed'),
      COALESCE((SELECT value FROM jsonb_to_recordset(v_sub.payload) AS x(label text, submitted text, value text) WHERE lower(label) = 'type' LIMIT 1), 'Karinderya'),
      COALESCE((SELECT submitted FROM jsonb_to_recordset(v_sub.payload) AS x(label text, submitted text) WHERE lower(label) IN ('location', 'address') LIMIT 1), ''),
      COALESCE((SELECT submitted FROM jsonb_to_recordset(v_sub.payload) AS x(label text, submitted text) WHERE lower(label) = 'hours' LIMIT 1), ''),
      COALESCE((SELECT submitted FROM jsonb_to_recordset(v_sub.payload) AS x(label text, submitted text) WHERE lower(label) = 'contact' LIMIT 1), ''),
      COALESCE((SELECT submitted FROM jsonb_to_recordset(v_sub.payload) AS x(label text, submitted text) WHERE lower(label) = 'price range' LIMIT 1), '')
    )
    RETURNING id INTO v_est_id;
  END IF;

  -- Update submission status
  UPDATE public.submissions
  SET status = 'approved',
      reviewed_by = auth.uid(),
      reviewed_at = now(),
      establishment_id = COALESCE(v_est_id, establishment_id)
  WHERE id = p_submission_id;

  -- Notify contributor
  INSERT INTO public.notifications (user_id, submission_id, status, title, message)
  VALUES (
    v_sub.submitted_by,
    p_submission_id,
    'approved',
    CASE v_sub.type
      WHEN 'price_change' THEN 'Price change approved'
      WHEN 'menu_update' THEN 'Menu update approved'
      WHEN 'new_listing' THEN 'Submission approved'
      WHEN 'business_info' THEN 'Business info approved'
    END,
    v_sub.place_name
  );
END;
$$;


ALTER FUNCTION "public"."approve_submission"("p_submission_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."handle_new_user"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
begin
  insert into public.profiles (id, email, name, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'name', ''),
    'user'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

<<<<<<< HEAD

ALTER FUNCTION "public"."handle_new_user"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."is_admin"() RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
=======
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Check if the signed-in user is an admin without triggering RLS recursion.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
>>>>>>> main
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'admin'
  );
$$;

<<<<<<< HEAD

ALTER FUNCTION "public"."is_admin"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."refresh_establishment_rating"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
=======
-- Recompute establishment rating and review_count whenever reviews change.
create or replace function public.refresh_establishment_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
>>>>>>> main
declare
  target_id uuid := coalesce(new.establishment_id, old.establishment_id);
begin
  update public.establishments
  set
    rating = coalesce(
      (select round(avg(rating)::numeric, 1) from public.reviews where establishment_id = target_id),
      0.0
    ),
    review_count = (select count(*) from public.reviews where establishment_id = target_id),
    updated_at = now()
  where id = target_id;
  return null;
end;
$$;

<<<<<<< HEAD

ALTER FUNCTION "public"."refresh_establishment_rating"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."reject_submission"("p_submission_id" "uuid", "p_reason" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_sub record;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Only admins can reject submissions';
  END IF;

  SELECT * INTO v_sub FROM public.submissions WHERE id = p_submission_id AND status = 'pending';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Submission not found or already reviewed';
  END IF;

  UPDATE public.submissions
  SET status = 'rejected',
      admin_note = p_reason,
      reviewed_by = auth.uid(),
      reviewed_at = now()
  WHERE id = p_submission_id;

  INSERT INTO public.notifications (user_id, submission_id, status, title, message)
  VALUES (v_sub.submitted_by, p_submission_id, 'rejected', 'Submission rejected', v_sub.place_name || ' – ' || p_reason);
END;
$$;


ALTER FUNCTION "public"."reject_submission"("p_submission_id" "uuid", "p_reason" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."request_submission_changes"("p_submission_id" "uuid", "p_note" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_sub record;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Only admins can request changes';
  END IF;

  SELECT * INTO v_sub FROM public.submissions WHERE id = p_submission_id AND status = 'pending';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Submission not found or already reviewed';
  END IF;

  UPDATE public.submissions
  SET status = 'changes_requested',
      admin_note = p_note,
      reviewed_by = auth.uid(),
      reviewed_at = now()
  WHERE id = p_submission_id;

  INSERT INTO public.notifications (user_id, submission_id, status, title, message)
  VALUES (v_sub.submitted_by, p_submission_id, 'changes_requested', 'Changes requested', v_sub.place_name || ' – ' || p_note);
END;
$$;


ALTER FUNCTION "public"."request_submission_changes"("p_submission_id" "uuid", "p_note" "text") OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."establishments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" "text" NOT NULL,
    "type" "text" NOT NULL,
    "address" "text" DEFAULT ''::"text" NOT NULL,
    "hours" "text" DEFAULT ''::"text" NOT NULL,
    "contact" "text" DEFAULT ''::"text" NOT NULL,
    "image_url" "text",
    "rating" numeric(2,1) DEFAULT 0.0 NOT NULL,
    "review_count" integer DEFAULT 0 NOT NULL,
    "price_range" "text" DEFAULT ''::"text" NOT NULL,
    "lat" double precision,
    "lng" double precision,
    "is_active" boolean DEFAULT true NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."establishments" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."meals" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "establishment_id" "uuid" NOT NULL,
    "name" "text" NOT NULL,
    "price" numeric(10,2) NOT NULL,
    "category" "text" DEFAULT 'Other'::"text" NOT NULL,
    "image_url" "text",
    "is_available" boolean DEFAULT true NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "meals_price_check" CHECK (("price" >= (0)::numeric))
);


ALTER TABLE "public"."meals" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."notifications" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "submission_id" "uuid",
    "status" "text" NOT NULL,
    "title" "text" NOT NULL,
    "message" "text" NOT NULL,
    "unread" boolean DEFAULT true NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "notifications_status_check" CHECK (("status" = ANY (ARRAY['pending'::"text", 'approved'::"text", 'changes_requested'::"text", 'rejected'::"text"])))
);


ALTER TABLE "public"."notifications" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."photos" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "establishment_id" "uuid",
    "meal_id" "uuid",
    "uploaded_by" "uuid" NOT NULL,
    "storage_path" "text" NOT NULL,
    "caption" "text" DEFAULT ''::"text" NOT NULL,
    "sort_order" integer DEFAULT 0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "photos_target_check" CHECK ((("establishment_id" IS NOT NULL) OR ("meal_id" IS NOT NULL)))
);


ALTER TABLE "public"."photos" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."profiles" (
    "id" "uuid" NOT NULL,
    "email" "text" NOT NULL,
    "name" "text" DEFAULT ''::"text" NOT NULL,
    "role" "text" DEFAULT 'user'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "profiles_role_check" CHECK (("role" = ANY (ARRAY['user'::"text", 'admin'::"text"])))
);


ALTER TABLE "public"."profiles" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."reviews" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "establishment_id" "uuid" NOT NULL,
    "user_id" "uuid" NOT NULL,
    "rating" integer NOT NULL,
    "comment" "text" DEFAULT ''::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "photo_path" "text",
    CONSTRAINT "reviews_photo_path_owner_check" CHECK ((("photo_path" IS NULL) OR ("photo_path" ~~ (("user_id")::"text" || '/%'::"text")))),
    CONSTRAINT "reviews_rating_check" CHECK ((("rating" >= 1) AND ("rating" <= 5)))
);


ALTER TABLE "public"."reviews" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."saved_items" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "establishment_id" "uuid",
    "meal_id" "uuid",
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "saved_items_target_check" CHECK ((("establishment_id" IS NOT NULL) OR ("meal_id" IS NOT NULL)))
);


ALTER TABLE "public"."saved_items" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."submissions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "establishment_id" "uuid",
    "place_name" "text" NOT NULL,
    "submitted_by" "uuid" NOT NULL,
    "type" "text" NOT NULL,
    "status" "text" DEFAULT 'pending'::"text" NOT NULL,
    "payload" "jsonb" DEFAULT '[]'::"jsonb" NOT NULL,
    "admin_note" "text",
    "reviewed_by" "uuid",
    "reviewed_at" timestamp with time zone,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "submissions_status_check" CHECK (("status" = ANY (ARRAY['pending'::"text", 'approved'::"text", 'changes_requested'::"text", 'rejected'::"text"]))),
    CONSTRAINT "submissions_type_check" CHECK (("type" = ANY (ARRAY['price_change'::"text", 'menu_update'::"text", 'new_listing'::"text", 'business_info'::"text"])))
);


ALTER TABLE "public"."submissions" OWNER TO "postgres";


ALTER TABLE ONLY "public"."establishments"
    ADD CONSTRAINT "establishments_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."meals"
    ADD CONSTRAINT "meals_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."notifications"
    ADD CONSTRAINT "notifications_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."photos"
    ADD CONSTRAINT "photos_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."photos"
    ADD CONSTRAINT "photos_storage_path_key" UNIQUE ("storage_path");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_email_key" UNIQUE ("email");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."reviews"
    ADD CONSTRAINT "reviews_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."saved_items"
    ADD CONSTRAINT "saved_items_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."submissions"
    ADD CONSTRAINT "submissions_pkey" PRIMARY KEY ("id");



CREATE INDEX "idx_dishes_establishment_id" ON "public"."meals" USING "btree" ("establishment_id");



CREATE INDEX "idx_notifications_user_created" ON "public"."notifications" USING "btree" ("user_id", "created_at" DESC);



CREATE INDEX "idx_photos_establishment" ON "public"."photos" USING "btree" ("establishment_id", "sort_order", "created_at");



CREATE INDEX "idx_photos_meal" ON "public"."photos" USING "btree" ("meal_id", "sort_order", "created_at");



CREATE INDEX "idx_photos_uploaded_by" ON "public"."photos" USING "btree" ("uploaded_by");



CREATE INDEX "idx_reviews_establishment_created" ON "public"."reviews" USING "btree" ("establishment_id", "created_at" DESC);



CREATE INDEX "idx_saved_items_user_id" ON "public"."saved_items" USING "btree" ("user_id");



CREATE INDEX "idx_submissions_reviewed_at" ON "public"."submissions" USING "btree" ("reviewed_at" DESC) WHERE ("reviewed_at" IS NOT NULL);



CREATE INDEX "idx_submissions_status_created" ON "public"."submissions" USING "btree" ("status", "created_at" DESC);



CREATE INDEX "idx_submissions_submitted_by" ON "public"."submissions" USING "btree" ("submitted_by", "created_at" DESC);



CREATE OR REPLACE TRIGGER "on_review_change" AFTER INSERT OR DELETE OR UPDATE ON "public"."reviews" FOR EACH ROW EXECUTE FUNCTION "public"."refresh_establishment_rating"();



ALTER TABLE ONLY "public"."meals"
    ADD CONSTRAINT "meals_establishment_id_fkey" FOREIGN KEY ("establishment_id") REFERENCES "public"."establishments"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."notifications"
    ADD CONSTRAINT "notifications_submission_id_fkey" FOREIGN KEY ("submission_id") REFERENCES "public"."submissions"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."notifications"
    ADD CONSTRAINT "notifications_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."photos"
    ADD CONSTRAINT "photos_establishment_id_fkey" FOREIGN KEY ("establishment_id") REFERENCES "public"."establishments"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."photos"
    ADD CONSTRAINT "photos_meal_id_fkey" FOREIGN KEY ("meal_id") REFERENCES "public"."meals"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."photos"
    ADD CONSTRAINT "photos_uploaded_by_fkey" FOREIGN KEY ("uploaded_by") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY ("id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."reviews"
    ADD CONSTRAINT "reviews_establishment_id_fkey" FOREIGN KEY ("establishment_id") REFERENCES "public"."establishments"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."reviews"
    ADD CONSTRAINT "reviews_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."saved_items"
    ADD CONSTRAINT "saved_items_establishment_id_fkey" FOREIGN KEY ("establishment_id") REFERENCES "public"."establishments"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."saved_items"
    ADD CONSTRAINT "saved_items_meal_id_fkey" FOREIGN KEY ("meal_id") REFERENCES "public"."meals"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."saved_items"
    ADD CONSTRAINT "saved_items_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."submissions"
    ADD CONSTRAINT "submissions_establishment_id_fkey" FOREIGN KEY ("establishment_id") REFERENCES "public"."establishments"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."submissions"
    ADD CONSTRAINT "submissions_reviewed_by_fkey" FOREIGN KEY ("reviewed_by") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."submissions"
    ADD CONSTRAINT "submissions_submitted_by_fkey" FOREIGN KEY ("submitted_by") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



CREATE POLICY "Admins create notifications" ON "public"."notifications" FOR INSERT WITH CHECK ("public"."is_admin"());



CREATE POLICY "Admins manage establishments" ON "public"."establishments" USING ("public"."is_admin"()) WITH CHECK ("public"."is_admin"());



CREATE POLICY "Admins manage meals" ON "public"."meals" USING ("public"."is_admin"()) WITH CHECK ("public"."is_admin"());



CREATE POLICY "Admins review submissions" ON "public"."submissions" FOR UPDATE USING ("public"."is_admin"()) WITH CHECK ("public"."is_admin"());



CREATE POLICY "Authenticated users can add own photos" ON "public"."photos" FOR INSERT WITH CHECK (("auth"."uid"() = "uploaded_by"));



CREATE POLICY "Authenticated users can create reviews" ON "public"."reviews" FOR INSERT WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Authenticated users can read profiles" ON "public"."profiles" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Authenticated users can submit pending entries" ON "public"."submissions" FOR INSERT WITH CHECK ((("auth"."uid"() = "submitted_by") AND ("status" = 'pending'::"text")));



CREATE POLICY "Establishments are publicly readable" ON "public"."establishments" FOR SELECT USING (true);



CREATE POLICY "Meals are publicly readable" ON "public"."meals" FOR SELECT USING (true);



CREATE POLICY "Owners or admins delete photos" ON "public"."photos" FOR DELETE USING ((("auth"."uid"() = "uploaded_by") OR "public"."is_admin"()));



CREATE POLICY "Owners or admins update photos" ON "public"."photos" FOR UPDATE USING ((("auth"."uid"() = "uploaded_by") OR "public"."is_admin"())) WITH CHECK ((("auth"."uid"() = "uploaded_by") OR "public"."is_admin"()));



CREATE POLICY "Photos are publicly readable" ON "public"."photos" FOR SELECT USING (true);



CREATE POLICY "Reviews are publicly readable" ON "public"."reviews" FOR SELECT USING (true);



CREATE POLICY "Users can update own name only" ON "public"."profiles" FOR UPDATE USING (("auth"."uid"() = "id")) WITH CHECK ((("auth"."uid"() = "id") AND ("role" = ( SELECT "p"."role"
   FROM "public"."profiles" "p"
  WHERE ("p"."id" = "auth"."uid"())))));



CREATE POLICY "Users can update own reviews" ON "public"."reviews" FOR UPDATE USING (("auth"."uid"() = "user_id")) WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Users manage own saved items" ON "public"."saved_items" USING (("auth"."uid"() = "user_id")) WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Users mark own notifications read" ON "public"."notifications" FOR UPDATE USING (("auth"."uid"() = "user_id")) WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Users or admins can delete reviews" ON "public"."reviews" FOR DELETE USING ((("auth"."uid"() = "user_id") OR "public"."is_admin"()));



CREATE POLICY "Users read own notifications" ON "public"."notifications" FOR SELECT USING (("auth"."uid"() = "user_id"));



CREATE POLICY "Users read own submissions and admins read all" ON "public"."submissions" FOR SELECT USING ((("auth"."uid"() = "submitted_by") OR "public"."is_admin"()));



ALTER TABLE "public"."establishments" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."meals" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."notifications" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."photos" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."profiles" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."reviews" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."saved_items" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."submissions" ENABLE ROW LEVEL SECURITY;


GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";



GRANT ALL ON FUNCTION "public"."approve_submission"("p_submission_id" "uuid") TO "authenticated";



GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "authenticated";



GRANT ALL ON FUNCTION "public"."is_admin"() TO "authenticated";



GRANT ALL ON FUNCTION "public"."reject_submission"("p_submission_id" "uuid", "p_reason" "text") TO "authenticated";



GRANT ALL ON FUNCTION "public"."request_submission_changes"("p_submission_id" "uuid", "p_note" "text") TO "authenticated";



GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."establishments" TO "anon";
GRANT ALL ON TABLE "public"."establishments" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."establishments" TO "service_role";



GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."meals" TO "anon";
GRANT ALL ON TABLE "public"."meals" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."meals" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."notifications" TO "anon";
GRANT SELECT,INSERT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN,UPDATE ON TABLE "public"."notifications" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."notifications" TO "service_role";



GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."photos" TO "anon";
GRANT SELECT,INSERT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."photos" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."photos" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."profiles" TO "anon";
GRANT SELECT,INSERT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN,UPDATE ON TABLE "public"."profiles" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."profiles" TO "service_role";



GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."reviews" TO "anon";
GRANT ALL ON TABLE "public"."reviews" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."reviews" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."saved_items" TO "anon";
GRANT ALL ON TABLE "public"."saved_items" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."saved_items" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."submissions" TO "anon";
GRANT SELECT,INSERT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN,UPDATE ON TABLE "public"."submissions" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."submissions" TO "service_role";



ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLES TO "service_role";







=======
drop trigger if exists on_review_change on public.reviews;
create trigger on_review_change
  after insert or update or delete on public.reviews
  for each row execute function public.refresh_establishment_rating();

-- Approve a pending submission, publish changes to establishments/meals
-- (including lat/lng coordinates), and notify the submitter.
drop function if exists public.approve_submission(uuid);
create or replace function public.approve_submission(p_submission_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sub public.submissions%rowtype;
  v_est_id uuid;
  v_name text;
  v_type text;
  v_address text;
  v_hours text;
  v_contact text;
  v_price_range text;
  v_lat double precision;
  v_lng double precision;
  v_elem jsonb;
  v_label text;
  v_submitted text;
  v_changed boolean;
  v_coord_parts text[];
  v_price numeric(10, 2);
  v_meal_id uuid;
  v_dishes jsonb;
  v_dishes_text text;
  v_dish jsonb;
  v_dish_part text;
  v_dish_match text[];
  v_dish_name text;
  v_dish_price_raw text;
  v_notif_title text;
begin
  if not public.is_admin() then
    raise exception 'Admin access required';
  end if;

  select * into v_sub
  from public.submissions
  where id = p_submission_id
  for update;

  if not found then
    raise exception 'Submission not found: %', p_submission_id;
  end if;

  v_est_id := v_sub.establishment_id;

  if v_sub.type <> 'new_listing' and v_est_id is null then
    select id into v_est_id
    from public.establishments
    where lower(name) = lower(trim(v_sub.place_name))
    limit 1;
  end if;

  if v_sub.type = 'new_listing' then
    for v_elem in select * from jsonb_array_elements(v_sub.payload)
    loop
      v_label := lower(trim(coalesce(v_elem ->> 'label', '')));
      v_submitted := trim(coalesce(v_elem ->> 'submitted', ''));

      if v_label = 'name' and v_submitted <> '' then
        v_name := v_submitted;
      elsif v_label = 'type' and v_submitted <> '' then
        v_type := v_submitted;
      elsif v_label in ('location', 'address') then
        v_address := v_submitted;
      elsif v_label = 'hours' then
        v_hours := v_submitted;
      elsif v_label = 'contact' then
        v_contact := v_submitted;
      elsif v_label = 'price range' then
        v_price_range := v_submitted;
      elsif v_label = 'dishes' then
        if jsonb_typeof(v_elem -> 'dishes') = 'array' then
          v_dishes := v_elem -> 'dishes';
        end if;
        if v_submitted <> '' then
          v_dishes_text := v_submitted;
        end if;
      elsif v_label in ('latitude', 'lat')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -90 and 90 then
        v_lat := v_submitted::double precision;
      elsif v_label in ('longitude', 'lng', 'lon', 'long')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -180 and 180 then
        v_lng := v_submitted::double precision;
      elsif v_label in ('coordinates', 'coords', 'map pin', 'pin')
        and v_submitted <> '' then
        v_coord_parts := regexp_split_to_array(v_submitted, '[\s,;]+');
        if array_length(v_coord_parts, 1) = 2 then
          if v_lat is null
            and v_coord_parts[1] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[1]::double precision between -90 and 90 then
            v_lat := v_coord_parts[1]::double precision;
          end if;
          if v_lng is null
            and v_coord_parts[2] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[2]::double precision between -180 and 180 then
            v_lng := v_coord_parts[2]::double precision;
          end if;
        end if;
      end if;
    end loop;

    insert into public.establishments (
      name, type, address, hours, contact, price_range, lat, lng
    )
    values (
      coalesce(nullif(v_name, ''), v_sub.place_name),
      coalesce(nullif(v_type, ''), 'Karinderya'),
      coalesce(v_address, ''),
      coalesce(v_hours, ''),
      coalesce(v_contact, ''),
      coalesce(v_price_range, ''),
      v_lat,
      v_lng
    )
    returning id into v_est_id;

    if v_dishes is not null and jsonb_array_length(v_dishes) > 0 then
      for v_dish in select * from jsonb_array_elements(v_dishes)
      loop
        v_dish_name := trim(coalesce(v_dish ->> 'name', ''));
        v_dish_price_raw := trim(coalesce(v_dish ->> 'price', ''));
        if v_dish_name = ''
          or v_dish_price_raw !~ '^₱?\s*[0-9]+(\.[0-9]+)?$' then
          continue;
        end if;

        v_price := regexp_replace(v_dish_price_raw, '[^0-9.]', '', 'g')::numeric(10, 2);

        select id into v_meal_id
        from public.meals
        where establishment_id = v_est_id
          and lower(name) = lower(v_dish_name)
        limit 1;

        if v_meal_id is null then
          insert into public.meals (establishment_id, name, price)
          values (v_est_id, v_dish_name, v_price);
        end if;
      end loop;
    elsif v_dishes_text is not null and v_dishes_text <> '' then
      foreach v_dish_part in array string_to_array(v_dishes_text, ';')
      loop
        v_dish_match := regexp_match(
          trim(v_dish_part),
          '^(.*)\s*[–-]\s*₱?\s*([0-9]+(?:\.[0-9]+)?)$'
        );
        if v_dish_match is null then
          continue;
        end if;

        v_dish_name := trim(v_dish_match[1]);
        if v_dish_name = '' then
          continue;
        end if;

        v_price := v_dish_match[2]::numeric(10, 2);

        select id into v_meal_id
        from public.meals
        where establishment_id = v_est_id
          and lower(name) = lower(v_dish_name)
        limit 1;

        if v_meal_id is null then
          insert into public.meals (establishment_id, name, price)
          values (v_est_id, v_dish_name, v_price);
        end if;
      end loop;
    end if;

  elsif v_sub.type = 'business_info' and v_est_id is not null then
    for v_elem in select * from jsonb_array_elements(v_sub.payload)
    loop
      v_changed := coalesce((v_elem ->> 'changed')::boolean, false);
      if not v_changed then
        continue;
      end if;

      v_label := lower(trim(coalesce(v_elem ->> 'label', '')));
      v_submitted := trim(coalesce(v_elem ->> 'submitted', ''));

      if v_label = 'name' and v_submitted <> '' then
        v_name := v_submitted;
      elsif v_label = 'type' and v_submitted <> '' then
        v_type := v_submitted;
      elsif v_label in ('location', 'address') and v_submitted <> '' and v_submitted <> '—' then
        v_address := v_submitted;
      elsif v_label = 'hours' and v_submitted <> '' and v_submitted <> '—' then
        v_hours := v_submitted;
      elsif v_label = 'contact' and v_submitted <> '' and v_submitted <> '—' then
        v_contact := v_submitted;
      elsif v_label = 'price range' and v_submitted <> '' and v_submitted <> '—' then
        v_price_range := v_submitted;
      elsif v_label in ('latitude', 'lat')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -90 and 90 then
        v_lat := v_submitted::double precision;
      elsif v_label in ('longitude', 'lng', 'lon', 'long')
        and v_submitted ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
        and v_submitted::double precision between -180 and 180 then
        v_lng := v_submitted::double precision;
      elsif v_label in ('coordinates', 'coords', 'map pin', 'pin')
        and v_submitted <> '' then
        v_coord_parts := regexp_split_to_array(v_submitted, '[\s,;]+');
        if array_length(v_coord_parts, 1) = 2 then
          if v_lat is null
            and v_coord_parts[1] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[1]::double precision between -90 and 90 then
            v_lat := v_coord_parts[1]::double precision;
          end if;
          if v_lng is null
            and v_coord_parts[2] ~ '^[+-]?([0-9]+(\.[0-9]+)?|\.[0-9]+)$'
            and v_coord_parts[2]::double precision between -180 and 180 then
            v_lng := v_coord_parts[2]::double precision;
          end if;
        end if;
      end if;
    end loop;

    update public.establishments
    set
      name = coalesce(v_name, name),
      type = coalesce(v_type, type),
      address = coalesce(v_address, address),
      hours = coalesce(v_hours, hours),
      contact = coalesce(v_contact, contact),
      price_range = coalesce(v_price_range, price_range),
      lat = coalesce(v_lat, lat),
      lng = coalesce(v_lng, lng),
      updated_at = now()
    where id = v_est_id;

  elsif v_sub.type in ('price_change', 'menu_update') and v_est_id is not null then
    for v_elem in select * from jsonb_array_elements(v_sub.payload)
    loop
      v_changed := coalesce((v_elem ->> 'changed')::boolean, false);
      if not v_changed then
        continue;
      end if;

      v_label := trim(coalesce(v_elem ->> 'label', ''));
      v_submitted := regexp_replace(coalesce(v_elem ->> 'submitted', ''), '[^0-9.]', '', 'g');
      if v_label = '' or v_submitted = '' or v_submitted !~ '^[0-9]+(\.[0-9]+)?$' then
        continue;
      end if;

      v_price := v_submitted::numeric(10, 2);

      select id into v_meal_id
      from public.meals
      where establishment_id = v_est_id
        and lower(name) = lower(v_label)
      limit 1;

      if v_meal_id is not null then
        update public.meals
        set price = v_price, updated_at = now()
        where id = v_meal_id;
      else
        insert into public.meals (establishment_id, name, price)
        values (v_est_id, v_label, v_price);
      end if;
    end loop;
  end if;

  update public.submissions
  set
    status = 'approved',
    reviewed_at = now(),
    reviewed_by = auth.uid(),
    establishment_id = coalesce(v_est_id, establishment_id)
  where id = p_submission_id;

  v_notif_title := case v_sub.type
    when 'price_change' then 'Price change approved'
    when 'menu_update' then 'Menu update approved'
    when 'new_listing' then 'Submission approved'
    when 'business_info' then 'Business info approved'
    else 'Submission approved'
  end;

  if v_sub.submitted_by is not null then
    insert into public.notifications (user_id, submission_id, status, title, message)
    values (v_sub.submitted_by, v_sub.id, 'approved', v_notif_title, v_sub.place_name);
  end if;
end;
$$;

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================

alter table public.profiles enable row level security;
alter table public.establishments enable row level security;
alter table public.meals enable row level security;
alter table public.reviews enable row level security;
alter table public.saved_items enable row level security;
alter table public.submissions enable row level security;
alter table public.notifications enable row level security;
alter table public.photos enable row level security;

-- Profiles
drop policy if exists "Profiles are readable by owner or admin" on public.profiles;
drop policy if exists "Authenticated users can read profiles" on public.profiles;
create policy "Authenticated users can read profiles"
  on public.profiles for select
  to authenticated
  using (true);

drop policy if exists "Users can update own name only" on public.profiles;
create policy "Users can update own name only"
  on public.profiles for update
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    and role = (select p.role from public.profiles p where p.id = auth.uid())
  );

-- Establishments & meals (public read, admin write)
drop policy if exists "Establishments are publicly readable" on public.establishments;
create policy "Establishments are publicly readable"
  on public.establishments for select
  using (true);

drop policy if exists "Admins manage establishments" on public.establishments;
create policy "Admins manage establishments"
  on public.establishments for all
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "Meals are publicly readable" on public.meals;
create policy "Meals are publicly readable"
  on public.meals for select
  using (true);

drop policy if exists "Admins manage meals" on public.meals;
create policy "Admins manage meals"
  on public.meals for all
  using (public.is_admin())
  with check (public.is_admin());

-- Reviews
drop policy if exists "Reviews are publicly readable" on public.reviews;
create policy "Reviews are publicly readable"
  on public.reviews for select
  using (true);

drop policy if exists "Authenticated users can create reviews" on public.reviews;
create policy "Authenticated users can create reviews"
  on public.reviews for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own reviews" on public.reviews;
drop policy if exists "Users can update or delete own reviews" on public.reviews;
create policy "Users can update own reviews"
  on public.reviews for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users or admins can delete reviews" on public.reviews;
create policy "Users or admins can delete reviews"
  on public.reviews for delete
  using (auth.uid() = user_id or public.is_admin());

-- Saved items
drop policy if exists "Users manage own saved items" on public.saved_items;
create policy "Users manage own saved items"
  on public.saved_items for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Submissions
drop policy if exists "Users read own submissions and admins read all" on public.submissions;
create policy "Users read own submissions and admins read all"
  on public.submissions for select
  using (auth.uid() = submitted_by or public.is_admin());

drop policy if exists "Authenticated users can submit pending entries" on public.submissions;
create policy "Authenticated users can submit pending entries"
  on public.submissions for insert
  with check (
    auth.uid() = submitted_by
    and status = 'pending'
  );

drop policy if exists "Admins review submissions" on public.submissions;
create policy "Admins review submissions"
  on public.submissions for update
  using (public.is_admin())
  with check (public.is_admin());

-- Notifications
drop policy if exists "Users read own notifications" on public.notifications;
create policy "Users read own notifications"
  on public.notifications for select
  using (auth.uid() = user_id);

drop policy if exists "Users mark own notifications read" on public.notifications;
create policy "Users mark own notifications read"
  on public.notifications for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Admins create notifications" on public.notifications;
create policy "Admins create notifications"
  on public.notifications for insert
  with check (public.is_admin());

-- Photos
drop policy if exists "Photos are publicly readable" on public.photos;
create policy "Photos are publicly readable"
  on public.photos for select
  using (true);

drop policy if exists "Authenticated users can add own photos" on public.photos;
create policy "Authenticated users can add own photos"
  on public.photos for insert
  with check (auth.uid() = uploaded_by);

drop policy if exists "Owners or admins update photos" on public.photos;
create policy "Owners or admins update photos"
  on public.photos for update
  using (auth.uid() = uploaded_by or public.is_admin())
  with check (auth.uid() = uploaded_by or public.is_admin());

drop policy if exists "Owners or admins delete photos" on public.photos;
create policy "Owners or admins delete photos"
  on public.photos for delete
  using (auth.uid() = uploaded_by or public.is_admin());

-- ============================================================================
-- STORAGE RLS (storage.objects, bucket 'photos')
-- Files must be uploaded under a folder named after the user's id.
-- ============================================================================

drop policy if exists "Photos bucket is publicly readable" on storage.objects;
create policy "Photos bucket is publicly readable"
  on storage.objects for select
  using (bucket_id = 'photos');

drop policy if exists "Users upload to own photos folder" on storage.objects;
create policy "Users upload to own photos folder"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Owners or admins delete photo files" on storage.objects;
create policy "Owners or admins delete photo files"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'photos'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );
>>>>>>> main
