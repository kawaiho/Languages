CREATE OR REPLACE PACKAGE C_B1302Q IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 生産計画自動完了
  概要   : 生産計画自動完了用に繰返生産完了SFDCのインターフェースファイルに
           データを追加する。
  名前   : C_B1302Q
  履歴   :
    2010-02-26  CR)TAKEUCHI  新規作成  V1.001
    2010-09-06  CR)ISHIGURO  修正      V1.002
     － 引数にマスタLocを追加する。
    2010-10-15  CR)ISHIGURO  修正      V1.003  A-HK10-058
     － 完了時点の予算単位ロケーション紐付けマスタから引落しロケーションを取得
        し、生産計画の値を置き換える。(2010-10-29 再修正、2010-11-01 再々修正)

    2013-02-14  CR)YAMAGATA  修正      V1.004
       ロケーション取得SQLの修正
         複数ロケーションが取得できた場合、ロケーションの昇順で1件のみ取得する。
*******************************************************************************/

  -- メイン関数（生産計画自動完了）
  FUNCTION fn_main_proc(
    p_ccn         IN  rp_sched.ccn%TYPE,
    -- 2010-09-06 cr)ishiguro add-start v1.002
    p_mas_loc     IN  rp_sched.mas_loc%TYPE,
    -- 2010-09-06 cr)ishiguro add-end
    p_comp_date   IN  rp_sched.rp_date%TYPE
  ) RETURN NUMBER;

END C_B1302Q;
/
CREATE OR REPLACE PACKAGE BODY C_B1302Q IS

  -- プログラム名
  c_program_name        CONSTANT VARCHAR2(8) := 'C_B1302Q';

-- 2013/02/14 CR)YAMAGATA ADD-START V1.004
    c_locdiv_matyard  CONSTANT VARCHAR2(2) := '04';   -- Loc区分：材料置き場
-- 2013/02/14 CR)YAMAGATA ADD-END

  -- 月初日開始フラグ
  --!▼●■●'Y'：月初日から計画完了日までを対象にする場合
  --!        空白１個：計画完了日のみを対象にする場合
  --!        関連して、C_B1301U.MAIN2.Default Logicを修正する必要がある。
  c_start_1st_day_of_month_flg  CONSTANT VARCHAR2(1) := ' ';

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 生産計画自動完了
  概要   : 生産計画自動完了用に繰返生産完了SFDCのインターフェースファイルに
           データを追加する。
  名前   : pr_main_proc
--------------------------------------------------------------------------------
  パラメタ一覧
  p_ccn       : IN  会社コード
  p_mas_loc   : IN  マスタLoc
  p_comp_date : IN  計画完了日
*******************************************************************************/
FUNCTION fn_main_proc(
    p_ccn         IN  rp_sched.ccn%TYPE,
    -- 2010-09-06 cr)ishiguro add-start v1.002
    p_mas_loc     IN  rp_sched.mas_loc%TYPE,
    -- 2010-09-06 cr)ishiguro add-end
    p_comp_date   IN  rp_sched.rp_date%TYPE
  ) RETURN NUMBER
IS

  -- ファンクション名
  c_function_name       CONSTANT CHAR(30) := 'fn_main_proc';

  c_backflush_on        CONSTANT q_sfrpcm.backflush%TYPE := 'Y';
  c_qa_stat             CONSTANT q_sfrpcm.qa_stat%TYPE := '3';

  v_comp_location       item_det.location%TYPE;
  v_comp_bin            item_det.bin%TYPE;

  v_row_count           NUMBER;                   -- 行番号
  v_start_date          DATE;                     -- 開始日

  -- 計画完了日の数量が残っている繰返生産計画の検索
  CURSOR  cur_rp_sched IS
    SELECT
      rp_data.ccn
     ,rp_data.mas_loc
     ,rp_data.item
     ,rp_data.revision
     ,rp_data.rp_sched
     ,rp_data.rp_date
     ,rp_data.rp_qty
     ,rp_data.location
     ,a_itccn.stock
    FROM (SELECT
            a_rpsched.ccn
           ,a_rpsched.mas_loc
           ,a_rpsched.item
           ,a_rpsched.revision
           ,a_rpsched.rp_sched
           ,a_rpsched.rp_date
           ,a_rp.location
           ,SUM(a_rpsched.rp_qty * DECODE(a_rpsched.rp_rc_code,'C',-1,1)) rp_qty
          FROM rp_sched a_rpsched
            INNER JOIN rp a_rp
               ON a_rp.ccn = a_rpsched.ccn
              AND a_rp.mas_loc = a_rpsched.mas_loc
              AND a_rp.item = a_rpsched.item
              AND a_rp.revision = a_rpsched.revision
              AND a_rp.rp_sched = a_rpsched.rp_sched
          WHERE a_rpsched.ccn = p_ccn
            -- 2010-09-06 cr)ishiguro add-start v1.002
            AND ( RTRIM(p_mas_loc, ' ') IS NULL
              OR  a_rpsched.mas_loc = p_mas_loc )
            -- 2010-09-06 cr)ishiguro add-end
            AND a_rpsched.rp_date BETWEEN v_start_date AND p_comp_date
            AND a_rp.mfg_close_date IS NULL
          GROUP BY
             a_rpsched.ccn
            ,a_rpsched.mas_loc
            ,a_rpsched.item
            ,a_rpsched.revision
            ,a_rpsched.rp_sched
            ,a_rpsched.rp_date
            ,a_rp.location
          HAVING SUM(a_rpsched.rp_qty * DECODE(a_rpsched.rp_rc_code,'C',-1,1)) > 0
         ) rp_data
           INNER JOIN item_ccn a_itccn
              ON rp_data.ccn = a_itccn.ccn
             AND rp_data.item = a_itccn.item
             AND rp_data.revision = a_itccn.revision
    ORDER BY
      rp_data.ccn
     ,rp_data.mas_loc
     ,rp_data.item
     ,rp_data.revision
     ,rp_data.rp_sched;

-- 2013/02/14 CR)YAMAGATA ADD-START  V1.004
    CURSOR cu_LOC   (p_VCcn         rp_sched.ccn%TYPE,
                     p_VMas_Loc     rp_sched.mas_loc%TYPE,
                     p_VItem        rp_sched.item%TYPE,
                     p_VRevision    rp_sched.revision%TYPE,
                     p_VRp_sched    rp_sched.rp_sched%TYPE,
                     p_VStart_date  c_x114d.effbeg_date%TYPE,
                     p_VComp_date   c_x114d.effbeg_date%TYPE) IS
       SELECT x.location
         FROM loc     l,
              c_x114d x
        WHERE x.ccn          = p_VCcn
          AND x.mas_loc      = p_VMas_Loc
          AND x.effbeg_date = (
                SELECT MAX(y.effbeg_date)
                  FROM c_x114d y
                 WHERE y.ccn      = x.ccn
                   AND y.mas_loc  = x.mas_loc
                   AND y.location = x.location
                   AND y.bin      = x.bin
                   AND y.effbeg_date <= p_VComp_date)
          AND x.budget_group = (
                SELECT s.user_alpha1
                  FROM rp_sched s
                 WHERE s.ccn        = p_VCcn
                   AND s.mas_loc    = p_VMas_Loc
                   AND s.item       = p_VItem
                   AND s.revision   = p_VRevision
                   AND s.rp_sched   = p_VRp_sched
                   AND s.rp_rc_code = 'R'
                   AND s.rp_date = (
                         SELECT MAX(t.rp_date)
                           FROM rp_sched t
                          WHERE t.ccn      = s.ccn
                            AND t.mas_loc  = s.mas_loc
                            AND t.item     = s.item
                            AND t.revision = s.revision
                            AND t.rp_sched = s.rp_sched
                            AND t.rp_date BETWEEN p_VStart_date
                                              AND p_VComp_date
                            AND t.rp_rc_code = s.rp_rc_code))
          AND l.ccn      = x.ccn
          AND l.mas_loc  = x.mas_loc
          AND l.location = x.location
          AND SUBSTR(l.user_alpha1, 1, 2) = c_locdiv_matyard
       ORDER BY x.location;
-- 2013/02/14 CR)YAMAGATA ADD-END

BEGIN

  ------------------------------------------
  -- 初期化
  ------------------------------------------

  v_row_count := 0;
  IF c_start_1st_day_of_month_flg = 'Y' THEN
  -- 月初日から計画完了日までを対象とする場合
    v_start_date := TO_DATE(TO_CHAR(p_comp_date,'YYYYMM') || '01','YYYYMMDD');
  ELSE
  -- 計画完了日のみを対象とする場合
    v_start_date := p_comp_date;
  END IF;

  -- [繰返生産完了SFDCのインターフェースファイル]のゴミレコードの削除
  DELETE
    FROM q_sfrpcm q
   -- 2010-09-06 cr)ishiguro mod-start v1.002
-- WHERE q.ccn = p_ccn;
   WHERE q.ccn = p_ccn
     AND ( RTRIM(p_mas_loc, ' ') IS NULL
       OR  q.mas_loc = p_mas_loc );
   -- 2010-09-06 cr)ishiguro mod-end

  -- 2010-10-15 cr)ishiguro add-start v1.003 (2010-10-29 再修正)
  -- [生産計画].Locを[予算単位Loc紐付け].Loc(Loc区分=材料置き場)に置換え
  -- ※予算単位には、対象期間内の最新日の[生産計画明細]．ユーザ英字１の値を使用
  --! 「対象期間」には複数日存在するように見えるが、現行仕様では、実は、
  --!  開始日＝終了日となっており、ただ１日である。
  --!※[予算単位Loc紐付け]が見つからない、または、複数存在する場合は、空白を設定
  DECLARE

    CURSOR cur_rp IS
      SELECT r.ccn,
             r.mas_loc,
             r.item,
             r.revision,
             r.rp_sched
        FROM rp r
       WHERE r.ccn = p_ccn
         AND ( RTRIM(p_mas_loc, ' ') IS NULL
           OR  r.mas_loc = p_mas_loc )
         AND r.mfg_close_date IS NULL
         AND EXISTS (
               SELECT *
                 FROM rp_sched s
                WHERE s.ccn      = r.ccn
                  AND s.mas_loc  = r.mas_loc
                  AND s.item     = r.item
                  AND s.revision = r.revision
                  AND s.rp_sched = r.rp_sched
                  AND s.rp_date BETWEEN v_start_date AND p_comp_date
                  AND s.rp_rc_code = 'R'
                  AND s.rp_qty > NVL((
                        SELECT t.rp_qty
                          FROM rp_sched t
                         WHERE t.ccn      = s.ccn
                           AND t.mas_loc  = s.mas_loc
                           AND t.item     = s.item
                           AND t.revision = s.revision
                           AND t.rp_sched = s.rp_sched
                           AND t.rp_date  = s.rp_date
                           AND t.rp_rc_code = 'C'), 0));

-- 2013/02/14 CR)YAMAGATA DEL-START V1.004
--    c_locdiv_matyard  CONSTANT VARCHAR2(2) := '04';   -- Loc区分：材料置き場
-- 2013/02/14 CR)YAMAGATA DEL-END
    v_location        rp.location%TYPE;               -- 材料置き場

  BEGIN

    FOR rec IN cur_rp LOOP

-- 2013/02/14 CR)YAMAGATA ADD-START  V1.004
      -- 予算単位のロケーション取得
      v_location := ' ';

      OPEN cu_LOC (rec.ccn,rec.mas_loc,rec.item,rec.revision,rec.rp_sched,v_start_date,p_comp_date);
      FETCH cu_LOC INTO v_location;
      CLOSE cu_LOC;
-- 2013/02/14 CR)YAMAGATA ADD-END

-- 2013/02/14 CR)YAMAGATA DEL-START  V1.004
--      BEGIN

--        SELECT s.location
--          INTO v_location
--          FROM (
--                 SELECT x.location,
--                        COUNT(*) OVER () found_count
--                   FROM loc     l,
--                        c_x114d x
--                  WHERE x.ccn          = rec.ccn
--                    AND x.mas_loc      = rec.mas_loc
--                    AND x.effbeg_date = (
--                          SELECT MAX(y.effbeg_date)
--                            FROM c_x114d y
--                           WHERE y.ccn      = x.ccn
--                             AND y.mas_loc  = x.mas_loc
--                             AND y.location = x.location
--                             AND y.bin      = x.bin
--                             AND y.effbeg_date <= p_comp_date)
--                    AND x.budget_group = (
--                          SELECT s.user_alpha1
--                            FROM rp_sched s
--                           WHERE s.ccn        = rec.ccn
--                             AND s.mas_loc    = rec.mas_loc
--                             AND s.item       = rec.item
--                             AND s.revision   = rec.revision
--                             AND s.rp_sched   = rec.rp_sched
--                             AND s.rp_rc_code = 'R'
--                             AND s.rp_date = (
--                                   SELECT MAX(t.rp_date)
--                                     FROM rp_sched t
--                                    WHERE t.ccn      = s.ccn
--                                      AND t.mas_loc  = s.mas_loc
--                                      AND t.item     = s.item
--                                      AND t.revision = s.revision
--                                      AND t.rp_sched = s.rp_sched
--                                      AND t.rp_date BETWEEN v_start_date
--                                                        AND p_comp_date
--                                      AND t.rp_rc_code = s.rp_rc_code))
--                    AND l.ccn      = x.ccn
--                    AND l.mas_loc  = x.mas_loc
--                    AND l.location = x.location
--                    AND SUBSTR(l.user_alpha1, 1, 2) = c_locdiv_matyard
--               ) s
--         WHERE s.found_count = 1;

--      EXCEPTION

--        WHEN NO_DATA_FOUND THEN
--        -- 見つからなかった場合、または、複数件見つかった場合
--          v_location := ' ';
--      END;
-- 2013/02/14 CR)YAMAGATA DEL-END

      -- [生産計画].Locを[予算単位Loc紐付け].Loc(材料置き場)に置換え
      UPDATE rp r
         SET r.location = v_location
       WHERE r.ccn      = rec.ccn
         AND r.mas_loc  = rec.mas_loc
         AND r.item     = rec.item
         AND r.revision = rec.revision
         AND r.rp_sched = rec.rp_sched;

    END LOOP;

  END;
  -- 2010-10-15 cr)ishiguro add-end

  ------------------------------------------
  -- 繰返生産自動完了データ作成
  ------------------------------------------
  FOR v_rp_sched IN cur_rp_sched LOOP

    IF v_rp_sched.stock = 'Y' THEN
      v_comp_location := v_rp_sched.location;
      v_comp_bin      := ' ';
    ELSE
      v_comp_location := ' ';
      v_comp_bin      := ' ';
    END IF;

    v_row_count := v_row_count + 1;

    INSERT INTO q_sfrpcm
           (ccn
           ,mas_loc
           ,item
           ,revision
           ,rp_sched
           ,q_sfrpcm_seq
           ,tran_date
           ,qa_stat
           ,complete_qty
           ,lot
           ,location
           ,bin
           ,sercontrol
           ,backflush
    ) VALUES (
            v_rp_sched.ccn
           ,v_rp_sched.mas_loc
           ,v_rp_sched.item
           ,v_rp_sched.revision
           ,v_rp_sched.rp_sched
           ,TO_CHAR(v_row_count,'FM00000000')
           ,v_rp_sched.rp_date
           ,c_qa_stat
           ,v_rp_sched.rp_qty
           ,' '
           ,v_comp_location
           ,v_comp_bin
           ,' '
           ,c_backflush_on
    );

  END LOOP;

  RETURN v_row_count;

END fn_main_proc;

END C_B1302Q;
/
