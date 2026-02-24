------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：かんばん所要量結果バックアップ
-- 　　英名（実名）：C_S303D
--                                   2018/04/12(Thu) 18:03:11
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S303D_BACK AS SELECT * FROM C_S303D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S303D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S303D (
    JOB_NO                          VARCHAR2(9) DEFAULT ' '  NOT NULL ,     -- バックアップ管理ナンバー
    DTL_NO                          NUMBER(6) DEFAULT 0  NOT NULL ,         -- 明細番号
    CCN                             VARCHAR2(6) DEFAULT ' ' ,               -- CCN
    MPS_TYPE                        VARCHAR2(3) DEFAULT ' ' ,               -- MPSタイプ
    MRP_CYCLE_ID                    VARCHAR2(4) DEFAULT ' ' ,               -- MRPサイクル
    MRP_LLC_HDR                     VARCHAR2(3) DEFAULT ' ' ,               -- ヘッダLLC
    MRP_LLC                         VARCHAR2(3) DEFAULT ' ' ,               -- LLC
    ITEM                            VARCHAR2(30) DEFAULT ' ' ,              -- 品目
    REVISION                        VARCHAR2(6) DEFAULT ' ' ,               -- 版数
    MRP_NET_SEQ                     VARCHAR2(15) DEFAULT ' ' ,              -- 連番
    DUE_DATE                        DATE ,                                  -- 上位品の納期
    PQX                             VARCHAR2(1) DEFAULT ' ' ,               -- 需要・供給区分
    SOURCE                          VARCHAR2(3) DEFAULT ' ' ,               -- 取引種類
    REFERENCE                       VARCHAR2(20) DEFAULT ' ' ,              -- 参照番号
    REF_LINE                        VARCHAR2(6) DEFAULT ' ' ,               -- 参照ライン
    MAS_LOC                         VARCHAR2(3) DEFAULT ' ' ,               -- マスタロケーション
    MOVE_FLAG                       VARCHAR2(1) DEFAULT ' ' ,               -- 移動可能フラグ
    ORD_QTY                         NUMBER(24,4) DEFAULT 0 ,                -- オーダ数
    DOCK_DEL_DATE                   DATE ,                                  -- 倉庫倉入日
    NEXT_ASSEM                      VARCHAR2(30) DEFAULT ' ' ,              -- 次組立
    NET_AVAIL_QTY                   NUMBER(24,4) DEFAULT 0 ,                -- 引当可能数
    CPO_IS_CONVERTED                VARCHAR2(1) DEFAULT ' ' ,               -- CPO変換済み
    RTNG_USED                       VARCHAR2(1) DEFAULT ' ' ,               -- 手順使用
    SCHED_CODE                      VARCHAR2(1) DEFAULT ' ' ,               -- スケジュール
    WO_ORD_QTY                      NUMBER(24,4) DEFAULT 0 ,                -- WOオーダ数
    NEXT_ASSEM_REVISION             VARCHAR2(6) DEFAULT ' ' ,               -- 次組立版数
    START_DATE                      DATE ,                                  -- 開始日
    CPO_CONV_DATE                   DATE ,                                  -- CPO変換日付
    CPO_CONV_QTY                    NUMBER(24,4) DEFAULT 0 ,                -- CPO変換数量
    CPO_CONV_DOCK_DEL_DATE          DATE ,                                  -- CPO倉庫納入日
    CPO_CONV_OPERATOR_ID            VARCHAR2(3) DEFAULT ' ' ,               -- CPO変換オペレータID
    ORDER_TYPE                      VARCHAR2(1) DEFAULT ' ' ,               -- オーダタイプ
    ORDER_NUM                       VARCHAR2(20) DEFAULT ' ' ,              -- オーダ番号
    ORDER_LINE                      VARCHAR2(4) DEFAULT ' ' ,               -- オーダライン
    RP_SCHED                        VARCHAR2(8) DEFAULT ' ' ,               -- RP_SCHED
    CPO_CONV_TIME                   VARCHAR2(6) DEFAULT ' ' ,               -- 変換時刻
    DUE_ADATE                       VARCHAR2(5) DEFAULT ' ' ,               -- 納期（数値）
    ALLOWABLE_CONV_QTY              NUMBER(24,4) DEFAULT 0 ,                -- ALLOWABLE_CONV_QTY
    PEGGED                          VARCHAR2(1) DEFAULT ' ' ,               -- 紐付け？
    APS_START_DATE                  DATE ,                                  -- APS_START_DATE
    APS_END_DATE                    DATE ,                                  -- APS_END_DATE
    APS_START_TIME                  VARCHAR2(6) DEFAULT ' ' ,               -- APS_START_TIME
    APS_END_TIME                    VARCHAR2(6) DEFAULT ' ' ,               -- APS_END_TIME
    ACCEPT_APS_DATES_FLAG           VARCHAR2(1) DEFAULT ' ' ,               -- ACCEPT_APS_DATES_FLAG
    FIX                             VARCHAR2(1) DEFAULT ' ' ,               -- FIX
    APS_PLAN_ID                     VARCHAR2(8) DEFAULT ' ' ,               -- APS_PLAN_ID
    ORDER_DEL_NUM                   VARCHAR2(3) DEFAULT ' ' ,               -- オーダ納入番号
    WC                              VARCHAR2(8) DEFAULT ' ' ,               -- ワークセンタ
    SOURCE_CCN                      VARCHAR2(6) DEFAULT ' ' ,               -- 元CCN
    SOURCE_MAS_LOC                  VARCHAR2(3) DEFAULT ' ' ,               -- 元マスタロケーション
    MAT_SUPPLY                      VARCHAR2(1) DEFAULT ' ' ,               -- 材料支給
    CPO_AUTO_CONV_TYPE              VARCHAR2(1) DEFAULT ' ' ,               -- CPO変換フラグ
    LOCATION                        VARCHAR2(8) DEFAULT ' ' ,               -- ロケーション
    ENT_NET_AVAIL_QTY               NUMBER(24,4) DEFAULT 0 ,                -- エンティティ引当可能数
    NOT_CONVERTIBLE                 VARCHAR2(1) DEFAULT ' ' ,               -- NOT_CONVERTIBLE
    MAS_LOC_TYPE                    VARCHAR2(1) DEFAULT ' ' ,               -- MAS_LOC_TYPE
    APS_DATES_SYNC                  VARCHAR2(1) DEFAULT ' ' ,               -- APS_DATES_SYNC
    PRODUCTION_BUCKET               VARCHAR2(20) DEFAULT ' ' ,              -- 製造バケット
    DEMAND_CUSTOMER                 VARCHAR2(10) DEFAULT ' ' ,              -- 需要顧客
    CUS_BUY_LOC                     VARCHAR2(6) DEFAULT ' ' ,               -- 顧客LOC
    SUB_BOM_USEQ                    VARCHAR2(5) DEFAULT ' ' ,               -- SUB_BOM_USEQ
    ALLOW_SUBSTITUTE                VARCHAR2(1) DEFAULT ' ' ,               -- ALLOW_SUBSTITUTE
    SUB_PRIORITY_ASC                VARCHAR2(1) DEFAULT ' ' ,               -- SUB_PRIORITY_ASC
    REQD_OR_SUB_ITEM                VARCHAR2(30) DEFAULT ' ' ,              -- 代替品目
    REQD_OR_SUB_REV                 VARCHAR2(6) DEFAULT ' ' ,               -- 代替版数
    SUB_RENETTING                   VARCHAR2(1) DEFAULT ' ' ,               -- SUB_RENETTING
    DUE_TIME                        VARCHAR2(6) DEFAULT ' ' ,               -- 納入時刻
    ORDER_DATE                      DATE ,                                  -- オーダ日付
    ORDER_TIME                      VARCHAR2(6) DEFAULT ' ' ,               -- オーダ時刻
    DOCK_DEL_TIME                   VARCHAR2(6) DEFAULT ' ' ,               -- 倉庫納入時刻
    START_TIME                      VARCHAR2(6) DEFAULT ' ' ,               -- 開始時刻
    SUB_EXC_GRP                     VARCHAR2(10) DEFAULT ' ' ,              -- SUB_EXC_GRP
    SUB_EXCL_GRP                    VARCHAR2(10) DEFAULT ' ' ,              -- SUB_EXCL_GRP
    USER_ALPHA1                     VARCHAR2(10) DEFAULT ' ' ,              -- ﾕｰｻﾞ文字1
    USER_ALPHA2                     VARCHAR2(20) DEFAULT ' ' ,              -- ﾕｰｻﾞ文字2
    USER_ALPHA3                     VARCHAR2(30) DEFAULT ' ' ,              -- ﾕｰｻﾞ文字3
    USER_NUM1                       NUMBER(11,4) DEFAULT 0 ,                -- ﾕｰｻﾞ数字1
    USER_NUM2                       NUMBER(24,4) DEFAULT 0 ,                -- ﾕｰｻﾞ数字2
    USER_NUM3                       NUMBER(24,4) DEFAULT 0 ,                -- ﾕｰｻﾞ数字3
    USER_DATE                       DATE ,                                  -- ﾕｰｻﾞ日付
    USER_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- ﾕｰｻﾞ時間
    LOCK_DATE                       DATE ,                                  -- タイムスタンプ日付
    LOCK_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- タイムスタンプ時刻
    INSERT_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ登録日時
    INSERT_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ登録元プログラム
    INSERT_ID                       VARCHAR2(20) DEFAULT ' ' ,              -- データ登録元リソース
    UPDATE_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ更新日時
    UPDATE_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ更新元プログラム
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' ' )              -- データ更新元リソース
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA1
    STORAGE ( INITIAL 64307K NEXT 6431K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S303D IS 'かんばん所要量結果バックアップ';

COMMENT ON COLUMN C_S303D.JOB_NO IS 'バックアップ管理ナンバー';
COMMENT ON COLUMN C_S303D.DTL_NO IS '明細番号';
COMMENT ON COLUMN C_S303D.CCN IS 'CCN';
COMMENT ON COLUMN C_S303D.MPS_TYPE IS 'MPSタイプ';
COMMENT ON COLUMN C_S303D.MRP_CYCLE_ID IS 'MRPサイクル';
COMMENT ON COLUMN C_S303D.MRP_LLC_HDR IS 'ヘッダLLC';
COMMENT ON COLUMN C_S303D.MRP_LLC IS 'LLC';
COMMENT ON COLUMN C_S303D.ITEM IS '品目';
COMMENT ON COLUMN C_S303D.REVISION IS '版数';
COMMENT ON COLUMN C_S303D.MRP_NET_SEQ IS '連番';
COMMENT ON COLUMN C_S303D.DUE_DATE IS '上位品の納期';
COMMENT ON COLUMN C_S303D.PQX IS '需要・供給区分';
COMMENT ON COLUMN C_S303D.SOURCE IS '取引種類';
COMMENT ON COLUMN C_S303D.REFERENCE IS '参照番号';
COMMENT ON COLUMN C_S303D.REF_LINE IS '参照ライン';
COMMENT ON COLUMN C_S303D.MAS_LOC IS 'マスタロケーション';
COMMENT ON COLUMN C_S303D.MOVE_FLAG IS '移動可能フラグ';
COMMENT ON COLUMN C_S303D.ORD_QTY IS 'オーダ数';
COMMENT ON COLUMN C_S303D.DOCK_DEL_DATE IS '倉庫倉入日';
COMMENT ON COLUMN C_S303D.NEXT_ASSEM IS '次組立';
COMMENT ON COLUMN C_S303D.NET_AVAIL_QTY IS '引当可能数';
COMMENT ON COLUMN C_S303D.CPO_IS_CONVERTED IS 'CPO変換済み';
COMMENT ON COLUMN C_S303D.RTNG_USED IS '手順使用';
COMMENT ON COLUMN C_S303D.SCHED_CODE IS 'スケジュール';
COMMENT ON COLUMN C_S303D.WO_ORD_QTY IS 'WOオーダ数';
COMMENT ON COLUMN C_S303D.NEXT_ASSEM_REVISION IS '次組立版数';
COMMENT ON COLUMN C_S303D.START_DATE IS '開始日';
COMMENT ON COLUMN C_S303D.CPO_CONV_DATE IS 'CPO変換日付';
COMMENT ON COLUMN C_S303D.CPO_CONV_QTY IS 'CPO変換数量';
COMMENT ON COLUMN C_S303D.CPO_CONV_DOCK_DEL_DATE IS 'CPO倉庫納入日';
COMMENT ON COLUMN C_S303D.CPO_CONV_OPERATOR_ID IS 'CPO変換オペレータID';
COMMENT ON COLUMN C_S303D.ORDER_TYPE IS 'オーダタイプ';
COMMENT ON COLUMN C_S303D.ORDER_NUM IS 'オーダ番号';
COMMENT ON COLUMN C_S303D.ORDER_LINE IS 'オーダライン';
COMMENT ON COLUMN C_S303D.RP_SCHED IS 'RP_SCHED';
COMMENT ON COLUMN C_S303D.CPO_CONV_TIME IS '変換時刻';
COMMENT ON COLUMN C_S303D.DUE_ADATE IS '納期（数値）';
COMMENT ON COLUMN C_S303D.ALLOWABLE_CONV_QTY IS 'ALLOWABLE_CONV_QTY';
COMMENT ON COLUMN C_S303D.PEGGED IS '紐付け？';
COMMENT ON COLUMN C_S303D.APS_START_DATE IS 'APS_START_DATE';
COMMENT ON COLUMN C_S303D.APS_END_DATE IS 'APS_END_DATE';
COMMENT ON COLUMN C_S303D.APS_START_TIME IS 'APS_START_TIME';
COMMENT ON COLUMN C_S303D.APS_END_TIME IS 'APS_END_TIME';
COMMENT ON COLUMN C_S303D.ACCEPT_APS_DATES_FLAG IS 'ACCEPT_APS_DATES_FLAG';
COMMENT ON COLUMN C_S303D.FIX IS 'FIX';
COMMENT ON COLUMN C_S303D.APS_PLAN_ID IS 'APS_PLAN_ID';
COMMENT ON COLUMN C_S303D.ORDER_DEL_NUM IS 'オーダ納入番号';
COMMENT ON COLUMN C_S303D.WC IS 'ワークセンタ';
COMMENT ON COLUMN C_S303D.SOURCE_CCN IS '元CCN';
COMMENT ON COLUMN C_S303D.SOURCE_MAS_LOC IS '元マスタロケーション';
COMMENT ON COLUMN C_S303D.MAT_SUPPLY IS '材料支給';
COMMENT ON COLUMN C_S303D.CPO_AUTO_CONV_TYPE IS 'CPO変換フラグ';
COMMENT ON COLUMN C_S303D.LOCATION IS 'ロケーション';
COMMENT ON COLUMN C_S303D.ENT_NET_AVAIL_QTY IS 'エンティティ引当可能数';
COMMENT ON COLUMN C_S303D.NOT_CONVERTIBLE IS 'NOT_CONVERTIBLE';
COMMENT ON COLUMN C_S303D.MAS_LOC_TYPE IS 'MAS_LOC_TYPE';
COMMENT ON COLUMN C_S303D.APS_DATES_SYNC IS 'APS_DATES_SYNC';
COMMENT ON COLUMN C_S303D.PRODUCTION_BUCKET IS '製造バケット';
COMMENT ON COLUMN C_S303D.DEMAND_CUSTOMER IS '需要顧客';
COMMENT ON COLUMN C_S303D.CUS_BUY_LOC IS '顧客LOC';
COMMENT ON COLUMN C_S303D.SUB_BOM_USEQ IS 'SUB_BOM_USEQ';
COMMENT ON COLUMN C_S303D.ALLOW_SUBSTITUTE IS 'ALLOW_SUBSTITUTE';
COMMENT ON COLUMN C_S303D.SUB_PRIORITY_ASC IS 'SUB_PRIORITY_ASC';
COMMENT ON COLUMN C_S303D.REQD_OR_SUB_ITEM IS '代替品目';
COMMENT ON COLUMN C_S303D.REQD_OR_SUB_REV IS '代替版数';
COMMENT ON COLUMN C_S303D.SUB_RENETTING IS 'SUB_RENETTING';
COMMENT ON COLUMN C_S303D.DUE_TIME IS '納入時刻';
COMMENT ON COLUMN C_S303D.ORDER_DATE IS 'オーダ日付';
COMMENT ON COLUMN C_S303D.ORDER_TIME IS 'オーダ時刻';
COMMENT ON COLUMN C_S303D.DOCK_DEL_TIME IS '倉庫納入時刻';
COMMENT ON COLUMN C_S303D.START_TIME IS '開始時刻';
COMMENT ON COLUMN C_S303D.SUB_EXC_GRP IS 'SUB_EXC_GRP';
COMMENT ON COLUMN C_S303D.SUB_EXCL_GRP IS 'SUB_EXCL_GRP';
COMMENT ON COLUMN C_S303D.USER_ALPHA1 IS 'ﾕｰｻﾞ文字1';
COMMENT ON COLUMN C_S303D.USER_ALPHA2 IS 'ﾕｰｻﾞ文字2';
COMMENT ON COLUMN C_S303D.USER_ALPHA3 IS 'ﾕｰｻﾞ文字3';
COMMENT ON COLUMN C_S303D.USER_NUM1 IS 'ﾕｰｻﾞ数字1';
COMMENT ON COLUMN C_S303D.USER_NUM2 IS 'ﾕｰｻﾞ数字2';
COMMENT ON COLUMN C_S303D.USER_NUM3 IS 'ﾕｰｻﾞ数字3';
COMMENT ON COLUMN C_S303D.USER_DATE IS 'ﾕｰｻﾞ日付';
COMMENT ON COLUMN C_S303D.USER_TIME IS 'ﾕｰｻﾞ時間';
COMMENT ON COLUMN C_S303D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S303D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S303D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S303D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S303D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S303D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S303D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S303D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S303D
    ADD CONSTRAINT PK_C_S303D PRIMARY KEY (JOB_NO,DTL_NO)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

