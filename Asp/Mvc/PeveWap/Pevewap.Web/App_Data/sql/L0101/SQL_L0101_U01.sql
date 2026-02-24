UPDATE    C_L201D L201
SET       L201.FIRST_APPLY_DATE     = NVL( L201.FIRST_APPLY_DATE, TRUNC( SYSDATE ) )
        , L201.FIRST_APPLY_USER     = NVL2( L201.FIRST_APPLY_DATE, L201.FIRST_APPLY_USER, :login_user1 )
        , L201.APPLY_DATE           = TRUNC( SYSDATE )
        , L201.APPLY_USER           = :login_user2
        , L201.STATUS               = :new_status
        , L201.LOCK_DATE            = TRUNC( SYSDATE )
        , L201.LOCK_TIME            = TO_CHAR( SYSDATE, 'HH24MISS' )
        , L201.UPDATE_DTM           = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
        , L201.UPDATE_PROGRAM       = :program_id
        , L201.UPDATE_ID            = :login_user3
WHERE     L201.CCN                  = :ccn
      AND L201.BUSINESS_PLAN_NO     = :business_plan_no
      AND (
                L201.LOCK_DATE          IS NULL
            OR  ( TO_CHAR( L201.LOCK_DATE, 'YYYY/MM/DD' ) || L201.LOCK_TIME ) <= :lock_datetime
          )