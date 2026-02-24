UPDATE  C_L201D 
SET     COMP_FLAG         = :comp_flag
      , LOCK_DATE         = TO_DATE( :lock_date, 'YYYY.MM.DD' )
      , LOCK_TIME         = :lock_time
      , UPDATE_DTM        = :update_dtm
      , UPDATE_PROGRAM    = :update_program
      , UPDATE_ID         = :update_id  
WHERE   CCN               = :ccn
    AND BUSINESS_PLAN_NO  = :business_plan_no
    AND LOCK_DATE         = TO_DATE( :load_lock_date, 'YYYY.MM.DD' )
    AND LOCK_TIME         = :load_lock_time