UPDATE  C_L201D L201
SET     L201.FIRST_KEIRI_APPR_DATE  = NVL( L201.FIRST_KEIRI_APPR_DATE, TRUNC( SYSDATE ) )
      , L201.FIRST_KEIRI_APPR_USER  = NVL2( L201.FIRST_KEIRI_APPR_DATE, L201.FIRST_KEIRI_APPR_USER, :login_user )
      , L201.KEIRI_APPR_DATE        = TRUNC( SYSDATE )
      , L201.KEIRI_APPR_USER        = :login_user
      , L201.STATUS                 = :newStatus
      , L201.LOCK_DATE              = TRUNC( SYSDATE )
      , L201.LOCK_TIME              = TO_CHAR( SYSDATE,  'HH24MISS' )
      , L201.UPDATE_DTM             = TO_CHAR( SYSDATE,  'YYYY/MM/DD HH24:MI:SS' )
      , L201.UPDATE_PROGRAM         = :program_id
      , L201.UPDATE_ID              = :login_user
WHERE   L201.CCN                    = :ccn
    AND L201.BUSINESS_PLAN_NO       = :business_plan_no
    AND L201.COMP_FLAG              = 'O'
    AND L201.BUDGET                 = :budget
    AND L201.STATUS                 = :curStatus
    AND (
              L201.LOCK_DATE IS NULL
          OR  ( TO_CHAR( L201.LOCK_DATE, 'YYYY/MM/DD' ) || L201.LOCK_TIME ) <= :lock_datetime
        )