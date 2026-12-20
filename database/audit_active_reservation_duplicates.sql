SELECT trip_id,
       booker_user_id,
       count(*) AS active_count,
       jsonb_agg(
           jsonb_build_object(
               'id', id,
               'status', status,
               'seat_count', seat_count,
               'submitted_at', submitted_at
           )
           ORDER BY submitted_at, id
       ) AS reservations
FROM public.reservations
WHERE status IN ('pending_review', 'confirmed', 'waitlisted', 'cancellation_requested')
GROUP BY trip_id, booker_user_id
HAVING count(*) > 1
ORDER BY active_count DESC, trip_id, booker_user_id;
