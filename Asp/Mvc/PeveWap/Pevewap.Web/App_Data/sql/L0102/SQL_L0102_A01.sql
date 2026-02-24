INSERT INTO C_L201D (
    CCN
  , BUSINESS_PLAN_NO
  , BUDGET
  , BUDGET_NAME
  , PROJECT_CODE
  , BUSINESS_PLAN_TYPE
  , PLAN_NAME
  , PERIOD_BEG
  , PERIOD_END
  , STATUS
  , FIRST_YM
  , CURRENT_YM
  , EXTEND_FLAG
  , EXTRA_FLAG
  , PURPOSE_L_CLASS
  , PURPOSE_S_CLASS
  , PURPOSE_OTHER
  , FREE_NOTE1
  , FREE_NOTE2
  , BUDGET_TYPE
  , COMP_FLAG
  , LOCK_DATE
  , LOCK_TIME
  , INSERT_DTM
  , INSERT_PROGRAM
  , INSERT_ID
  , UPDATE_DTM
  , UPDATE_PROGRAM
  , UPDATE_ID
) VALUES( 
   :ccn
  ,:business_plan_no
  ,:budget
  ,:budget_name
  ,:project_code
  ,:business_plan_type
  ,:plan_name
  ,:period_beg
  ,:period_end
  ,:status
  ,:first_ym
  ,:current_ym
  ,:extend_flag
  ,:extra_flag
  ,:purpose_l_class
  ,:purpose_s_class
  ,:purpose_other
  ,:free_note1
  ,:free_note2
  ,:budget_type
  ,:comp_flag
  ,TO_DATE( :lock_date, 'YYYY.MM.DD' )
  ,:lock_time
  ,:insert_dtm
  ,:insert_program
  ,:insert_id
  ,:update_dtm
  ,:update_program
  ,:update_id
)