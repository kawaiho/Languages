UPDATE    C_L205D
SET       EXTEND_FLAG       = :extend_flag
        , LOCK_DATE         = :lock_date
        , LOCK_TIME         = :lock_time
        , UPDATE_DTM        = :update_dtm
        , UPDATE_PROGRAM    = :update_program
        , UPDATE_ID         = :update_id
WHERE     CCN               = :ccn
      AND BUSINESS_PLAN_NO  = :business_plan_no