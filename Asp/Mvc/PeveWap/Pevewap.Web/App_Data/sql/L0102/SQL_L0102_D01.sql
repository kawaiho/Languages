DELETE
FROM      C_L201D
WHERE     CCN               = :ccn
      AND BUSINESS_PLAN_NO  = :business_plan_no
      AND LOCK_DATE         = TO_DATE( :load_lock_date, 'YYYY.MM.DD' )
      AND LOCK_TIME         = :load_lock_time