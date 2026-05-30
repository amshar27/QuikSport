-- Promotions table
CREATE TABLE public.promotions (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  promo_name text NOT NULL,
  promo_code text NOT NULL UNIQUE,
  discount_type text NOT NULL CHECK (discount_type IN ('percentage', 'fixed')),
  discount_value numeric NOT NULL CHECK (discount_value > 0),
  start_date date NOT NULL,
  end_date date NOT NULL,
  conditions text,
  is_active boolean DEFAULT true,
  CONSTRAINT promotions_pkey PRIMARY KEY (id)
);

-- Add event grouping to bookings
ALTER TABLE public.bookings
  ADD COLUMN event_group_id uuid NULL,
  ADD COLUMN event_name text NULL,
  ADD COLUMN promotion_id bigint NULL REFERENCES public.promotions(id),
  ADD COLUMN discount_amount numeric DEFAULT 0;

-- Index for event grouping
CREATE INDEX idx_bookings_event_group ON public.bookings(event_group_id);
