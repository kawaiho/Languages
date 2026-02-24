create or replace PACKAGE C_U0102Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 生産日報及び見える化用関数
  概要   : 
  名前   : C_U0102Q
  履歴   : 
    2016-05-19  FW)Agata     新規作成  V1.001
    2018-02-16  FW)Agata     修正      V1.002
         ・ゾーンコード取得関数を実装
         ・タクトタイム取得関数を実装
*******************************************************************************/
-- ゾーンコード取得関数
FUNCTION get_zone_cd
    ( p_ccn          c_a116d.ccn%type
    , p_budget_group c_a116d.budget_group%type
    , p_line         c_a116d.line%type
    , p_effbeg_date  c_a116d.effbeg_date%type
    ) 
RETURN VARCHAR2;

-- タクトタイム取得関数
FUNCTION get_tact_time
    ( p_ccn          c_u105d.ccn%type
    , p_budget_group c_u105d.budget_group%type
    , p_line         c_u105d.line%type
    , p_car          c_u105d.car%type
    , p_bind_qty     c_u105d.bind_qty%type
    , p_date         c_u105d.effdt_st%type
    , p_rh_div       c_u105d.user_alpha1%type
    ) 
RETURN NUMBER;

END C_U0102Q;
/
create or replace PACKAGE BODY C_U0102Q AS
/*******************************************************************************
  タイプ : ファンクション
  機能   : ゾーンコード取得
  概要   : ゾーンコードを取得する。
  名前   : get_zone_cd
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn            : IN  会社コード
    p_budget_group   : IN  予算単位
    p_line           : IN  ライン
    p_effbeg_date    : IN  有効日
*******************************************************************************/
-- ゾーンコード取得関数
FUNCTION get_zone_cd
    ( p_ccn          c_a116d.ccn%type
    , p_budget_group c_a116d.budget_group%type
    , p_line         c_a116d.line%type
    , p_effbeg_date  c_a116d.effbeg_date%type
    ) 
RETURN VARCHAR2
IS
    v_zone_cd c_a116d.zone_cd%type;
BEGIN
    -- LINE別の設定を優先し、ZONE_CDを取得
    BEGIN
        WITH A116 AS
          ( SELECT ZONE_CD            -- パラメタの有効日・予算単位・LINEを条件に抽出し、最大有効日降順にソート
                 , row_number()
                   OVER ( ORDER BY EFFBEG_DATE DESC
                        ) AS JYUN
              FROM C_A116D
             WHERE CCN          = p_ccn
               AND BUDGET_GROUP = p_budget_group
               AND LINE         = p_line
               AND EFFBEG_DATE <= p_effbeg_date
          )
        SELECT ZONE_CD into v_zone_cd -- 先頭のZONE_CDを取得
          FROM A116
         WHERE A116.JYUN = 1
        ;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
                v_zone_cd := ' ';
    END;
    IF v_zone_cd = ' ' THEN
    -- LINE別の設定が存在しなかった時は、LINE昇順で先頭のZONE_CDを取得
        BEGIN
            WITH A116B AS                 -- パラメタの有効日・予算単位を条件に抽出し、LINE別に有効日降順にソート
              ( SELECT ZONE_CD
                     , LINE
                     , row_number()
                       OVER ( PARTITION BY LINE
                                  ORDER BY EFFBEG_DATE DESC
                            ) AS JYUN
                  FROM C_A116D
                 WHERE CCN          = p_ccn
                   AND BUDGET_GROUP = p_budget_group
                   AND EFFBEG_DATE <= p_effbeg_date
              ),
            A116L AS                      -- LINE別に有効日が最大であることを条件に抽出し、LINE昇順にソート
              ( SELECT ZONE_CD
                     , row_number()
                       OVER ( ORDER BY LINE
                            ) AS JYUN
                  FROM A116B
                 WHERE A116B.JYUN = 1
              )
            SELECT ZONE_CD into v_zone_cd -- 先頭のZONE_CDを取得
              FROM A116L
             WHERE A116L.JYUN = 1
            ;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                    v_zone_cd := ' ';
        END;
    END IF;
    RETURN v_zone_cd;
END get_zone_cd;

/*******************************************************************************
  タイプ : ファンクション
  機能   : タクトタイム取得
  概要   : タクトタイムを取得する。
  名前   : get_tact_time
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn            : IN  会社コード
    p_budget_group   : IN  予算単位
    p_line           : IN  ライン
    p_car            : IN  車種
    p_bind_qty       : IN  拘束数
    p_rh_div         : IN  号補区分
*******************************************************************************/
-- ゾーンコード取得関数
FUNCTION get_tact_time
    ( p_ccn          c_u105d.ccn%type
    , p_budget_group c_u105d.budget_group%type
    , p_line         c_u105d.line%type
    , p_car          c_u105d.car%type
    , p_bind_qty     c_u105d.bind_qty%type
    , p_date         c_u105d.effdt_st%type
    , p_rh_div       c_u105d.user_alpha1%type
    )  
RETURN NUMBER
IS
    v_rh_div         c_u105d.user_alpha1%type;
    v_tact_time      c_u105d.tact%type;
BEGIN
    --1回目
    CASE p_rh_div 
        WHEN '1' THEN v_rh_div := '1' ;
        WHEN '2' THEN v_rh_div := '2' ;
        ELSE          v_rh_div := ' ' ;
    END CASE;
    BEGIN
        SELECT U105.TACT
          INTO v_tact_time
          FROM C_U105d U105
         WHERE u105.del_flg  <> '1'
           and p_ccn          = u105.ccn         
           and p_budget_group = u105.budget_group
           and p_line         = u105.line        
           and p_car          = u105.car         
           and p_bind_qty     = u105.BIND_QTY    
           and p_date        >= to_date(to_char(u105.effdt_st,'YYYY-MM-DD')||substr(u105.EFFTM_ST,1,4),'YYYY-MM-DDHH24Mi')
           and p_date        <= nvl(to_date(to_char(u105.effdt_ed,'YYYY-MM-DD')||substr(u105.efftm_ed,1,4),'YYYY-MM-DDHH24Mi'),sysdate)
           and v_rh_div       = substr(u105.user_alpha1,1,1)
        ;
        RETURN v_tact_time;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
             NULL;
    END;

    --2回目
    CASE p_rh_div 
        WHEN '1' THEN v_rh_div := ' ' ;
        WHEN '2' THEN v_rh_div := ' ' ;
        ELSE          v_rh_div := '1' ;
    END CASE;
    BEGIN
        SELECT U105.TACT
          INTO v_tact_time
          FROM C_U105d U105
         WHERE u105.del_flg  <> '1'
           and p_ccn          = u105.ccn         
           and p_budget_group = u105.budget_group
           and p_line         = u105.line        
           and p_car          = u105.car         
           and p_bind_qty     = u105.BIND_QTY    
           and p_date        >= to_date(to_char(u105.effdt_st,'YYYY-MM-DD')||substr(u105.EFFTM_ST,1,4),'YYYY-MM-DDHH24Mi')
           and p_date        <= nvl(to_date(to_char(u105.effdt_ed,'YYYY-MM-DD')||substr(u105.efftm_ed,1,4),'YYYY-MM-DDHH24Mi'),sysdate)
           and v_rh_div       = substr(u105.user_alpha1,1,1)
        ;
        RETURN v_tact_time;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
             NULL;
    END;

    --3回目
    v_rh_div := '2' ;
    BEGIN
        SELECT U105.TACT
          INTO v_tact_time
          FROM C_U105d U105
         WHERE u105.del_flg  <> '1'
           and p_ccn          = u105.ccn         
           and p_budget_group = u105.budget_group
           and p_line         = u105.line        
           and p_car          = u105.car         
           and p_bind_qty     = u105.BIND_QTY    
           and p_date        >= to_date(to_char(u105.effdt_st,'YYYY-MM-DD')||substr(u105.EFFTM_ST,1,4),'YYYY-MM-DDHH24Mi')
           and p_date        <= nvl(to_date(to_char(u105.effdt_ed,'YYYY-MM-DD')||substr(u105.efftm_ed,1,4),'YYYY-MM-DDHH24Mi'),sysdate)
           and v_rh_div       = substr(u105.user_alpha1,1,1)
        ;
        RETURN v_tact_time;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
             RETURN 0;
    END;

END get_tact_time;

END C_U0102Q;
