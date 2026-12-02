-- ATDE-33-T02: cada hora; cada empresa recibe su día local la primera corrida tras su medianoche (idempotente).
select cron.schedule('create-daily-trips', '5 * * * *', 'select private.create_daily_trips()');
