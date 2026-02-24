using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Collections.Generic;
using System.Data;
using System.Text;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 稟議決裁固定資産設定コントローラー
    /// </summary>
    public class L0401Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="param">画面遷移パラメータ</param>
        /// <returns></returns>
        public ActionResult Load(L0401Model model, L0401Model.L0401Param param)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query == null)
                {
                    //初回表示の場合、画面遷移パラメータで受け取った伝票番号を設定する。
                    model.Query.ORDER_NUM = param.ORDER_NUM ?? model.Query.ORDER_NUM;
                    //検索を実行する。
                    return Search(model);
                }
                else
                {
                    //前回の条件部を復元する。
                    model.Query = (L0401Model.L0401Query)query;
                    //前回の検索結果を復元する。
                    model.Result = (L0401Model.L0401Result)Session[SystemConst.SESSION_KEY.L0401_RESULT];
                    if (!string.IsNullOrEmpty(model.Query.TARGET))
                    {
                        int rowIndex = GetRowIndexFromTarget(model.Query.TARGET);
                        if (0 <= rowIndex && rowIndex < model.Result.Table.Rows.Count)
                        {
                            SetDataRowFromParam(model.Result.Table.Rows[rowIndex], param);
                            model.Result.Table.AcceptChanges();
                            //反映結果を保存
                            Session[SystemConst.SESSION_KEY.L0401_RESULT] = model.Result;
                        }
                    }
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Search(L0401Model model)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null) model.Query = (L0401Model.L0401Query)query;
                //伝票番号を条件に固定資産情報を検索する。
                L0401Transaction st = new L0401Transaction(this.Dao);
                st.Search(model);
                //初期検索結果を複製して保持する。
                model.Result.SaveInitialTable();
                //条件部を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0401_RESULT] = model.Result;
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0401Model model = new L0401Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0401Model;
                }
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                    topMenu.AddBumonButton("Regist", SystemConst.HEADER_BUTTON.REGIST);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
            }
            finally
            {
                base.OnActionExecuted(filterContext);
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 追加アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Add(L0401Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0401Transaction st = new L0401Transaction(Dao);
                if (Session[SystemConst.SESSION_KEY.L0401_RESULT] != null)
                {
                    L0401Model.L0401Result result = (L0401Model.L0401Result)Session[SystemConst.SESSION_KEY.L0401_RESULT];
                    //画面の入力内容をデータテーブルに保持
                    st.SaveGridInputValue(model, result.Table);
                    DataRow newRow = result.Table.NewRow();
                    //新規行の初期値を設定
                    int rowCount = result.Table.Rows.Count;
                    newRow["ROWKEY"] = rowCount.ToString();
                    newRow["ROWNUM"] = rowCount + 1;
                    newRow["DIVIDED_AMT"] = 0;
                    //新規行を追加
                    result.Table.Rows.Add(newRow);
                    //変更結果をコミット
                    result.Table.AcceptChanges();
                    //検索結果に反映
                    model.Result = result;
                    //ビュー表示形式に変換
                    st.ConvertValueForView(model.Result);
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 削除アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Delete(L0401Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0401Transaction st = new L0401Transaction(Dao);
                if (Session[SystemConst.SESSION_KEY.L0401_RESULT] != null)
                {
                    L0401Model.L0401Result result = (L0401Model.L0401Result)Session[SystemConst.SESSION_KEY.L0401_RESULT];
                    //編集部の入力内容をデータテーブルに保持
                    st.SaveGridInputValue(model, result.Table);
                    DataRow[] selectedRows = result.Table.Select("CHECKED='checked'");
                    //選択行を削除
                    foreach (DataRow row in selectedRows) row.Delete();
                    //削除結果をコミット
                    result.Table.AcceptChanges();
                    //ROWKEYとROWNUMを振り直す
                    for (int idxRow = 0; idxRow < result.Table.Rows.Count; idxRow++)
                    {
                        result.Table.Rows[idxRow]["ROWKEY"] = idxRow.ToString();
                        result.Table.Rows[idxRow]["ROWNUM"] = (idxRow + 1);
                    }
                    //GridEditの配列を再構築
                    model.GridEdit = new List<L0401Model.L0401GridEdit>(result.Table.Rows.Count);
                    //変更結果をコミット
                    result.Table.AcceptChanges();
                    //振替金額計と残金額を再計算
                    if (0 < result.Table.Rows.Count)
                    {
                        object sumValue = null;
                        decimal dividedAmt = 0;
                        decimal ordAmt = 0;
                        sumValue = result.Table.Compute("SUM(DIVIDED_AMT)", null);
                        decimal.TryParse(model.Query.ORD_AMT, out ordAmt);
                        if (DBNull.Value.Equals(sumValue))
                        {
                            model.Query.DIVIDED_AMT_SUM = "0";
                            model.Query.LEFT_AMT = model.Query.ORD_AMT;
                        }
                        else
                        {
                            decimal.TryParse(sumValue.ToString(), out dividedAmt);
                            model.Query.DIVIDED_AMT_SUM = dividedAmt.ToString("#,0");
                            model.Query.LEFT_AMT = (ordAmt - dividedAmt).ToString("#,0");
                        }
                    }
                    else
                    {
                        model.Query.DIVIDED_AMT_SUM = "0";
                        model.Query.LEFT_AMT = model.Query.ORD_AMT;
                    }
                    //変更結果をコミット
                    result.Table.AcceptChanges();
                    //検索結果に反映
                    model.Result = result;
                    //ビュー表示形式に変換
                    st.ConvertValueForView(model.Result);
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 出力アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0401Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0401Transaction st = new L0401Transaction(this.Dao);
                //検索結果をセッションから復元
                if (Session[SystemConst.SESSION_KEY.L0401_RESULT] != null)
                {
                    var result = (L0401Model.L0401Result)Session[SystemConst.SESSION_KEY.L0401_RESULT];
                    //画面入力した内容をデータテーブルに設定
                    st.SaveGridInputValue(model, result.Table);
                    model.Result = result;
                    model.Query.TotalCount = model.Result.Table.Rows.Count;
                }
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0401);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    model.Result = new L0401Model.L0401Result();
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0401).Title;
                // ファイルを読み込むバイト型配列を作成する
                byte[] bs = ExcelUtil.CreateSimpleReport(model.Result, title);
                return File(bs, "application/excel", string.Format("project_{0}_{1}.xlsx", Session.GetUser().UserCode, DateTime.Now.ToString()));
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 画面遷移
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0401Model model)
        {
            LogUtil.MethodStart();
            try
            {
                if (Session[SystemConst.SESSION_KEY.L0401_RESULT] != null)
                {
                    L0401Transaction st = new L0401Transaction(Dao);
                    L0401Model.L0401Result result = (L0401Model.L0401Result)Session[SystemConst.SESSION_KEY.L0401_RESULT];
                    DataTable dt = result.Table;
                    //編集部の入力内容をデータテーブルに保持する。
                    st.SaveGridInputValue(model, dt);
                    //検索結果に反映する。
                    model.Result = result;
                    //検索結果を退避する。
                    Session[SystemConst.SESSION_KEY.L0401_RESULT] = model.Result;
                }
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                string assetsNo = string.Empty;
                string revision = string.Empty;
                //画面遷移パラメータから固定資産番号、版数を取得する。
                GetAssetsNoFromParam(model.Query.REDIRECT_PARAM, out assetsNo, out revision);
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0905:
                        //固定資産検索ダイアログ
                        L0905Model.L0905Query l0905query = new L0905Model.L0905Query();
                        l0905query.ASSETS_NO = assetsNo;
                        l0905query.REVISION = revision;
                        l0905query.STATUS = SystemConst.STATUS.MODYFING;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0905query);
                        break;
                    case SystemConst.SCREEN_ID.L0403:
                        //固定資産金額内訳
                        L0403Model.L0403Query l0403query = new L0403Model.L0403Query();
                        l0403query.ASSETS_NO = assetsNo;
                        l0403query.REVISION = revision;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0403query);
                        break;
                }
                return redirect;
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 登録アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Regist(L0401Model model)
        {
            LogUtil.MethodStart();
            try
            {
                if (Session[SystemConst.SESSION_KEY.L0401_RESULT] != null)
                {
                    L0401Transaction st = new L0401Transaction(Dao);
                    L0401Model.L0401Result result = (L0401Model.L0401Result)Session[SystemConst.SESSION_KEY.L0401_RESULT];
                    DataTable dt = result.Table;
                    //編集部の入力内容をデータテーブルに保持
                    st.SaveGridInputValue(model, dt);
                    //編集部の内容をモデルに反映
                    model.Result = result;
                    //入力チェック
                    bool validResult = RegistValidation(model, st);
                    if (validResult)
                    {
                        //登録処理
                        RegistImpl(model, st);
                        //正常終了時は再検索する。
                        if (errorModels.MsgInfo.Count == 0) return Search(model);
                    }
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>
        ///   true: 入力チェックOK
        ///   false: 入力チェックエラー
        /// </returns>
        private bool RegistValidation(L0401Model model, L0401Transaction st)
        {
            //重複チェック用のディクショナリ
            Dictionary<string, object> keys = new Dictionary<string, object>();
            DataTable dt = model.Result.Table;
            string itemFormat = "GridEdit[{0}].{1}";
            string assetsFormat = "(固定資産番号 = {0}, 版数 = {1})";
            string assetsNo;
            string revision;
            string itemName;
            StringBuilder appendMsg = null;
            for (int idxRow = 0; idxRow < dt.Rows.Count; idxRow++)
            {
                assetsNo = StringUtil.ToStr(dt.Rows[idxRow]["ASSETS_NO"]);
                revision = StringUtil.ToStr(dt.Rows[idxRow]["REVISION"]);
                //必須チェック
                if (string.IsNullOrWhiteSpace(assetsNo))
                {
                    itemName = string.Format(itemFormat, idxRow, "ASSETS_NO");
                    appendMsg = new StringBuilder(string.Format("({0}行目)", idxRow + 1));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1135, appendMsg, "固定資産");
                    break;
                }
                //重複行チェック
                if (keys.ContainsKey(assetsNo + revision))
                {
                    itemName = string.Format(itemFormat, idxRow, "ASSETS_NO");
                    appendMsg = new StringBuilder(string.Format(assetsFormat, assetsNo, revision));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1136, appendMsg, "固定資産番号");
                    break;
                }
                //振分金額チェック
                string inputAmt = model.GridEdit[idxRow].DIVIDED_AMT.Replace(",", "");
                decimal checkAmt;
                if (!decimal.TryParse(inputAmt, out checkAmt))
                {
                    //数値以外
                    itemName = string.Format(itemFormat, idxRow, "DIVIDED_AMT");
                    appendMsg = new StringBuilder(string.Format(assetsFormat, assetsNo, revision));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1125, appendMsg, "振分金額");
                    break;
                }
                if (12 < inputAmt.Length)
                {
                    //長さ超過
                    itemName = string.Format(itemFormat, idxRow, "DIVIDED_AMT");
                    appendMsg = new StringBuilder(string.Format(assetsFormat, assetsNo, revision));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1102, appendMsg, "振分金額", "12");
                    break;
                }
                //備考チェック
                if (50 < ValidateUtil.LenB(model.GridEdit[idxRow].REMARKS))
                {
                    //長さ超過
                    itemName = string.Format(itemFormat, idxRow, "REMARKS");
                    appendMsg = new StringBuilder(string.Format(assetsFormat, assetsNo, revision));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1102, appendMsg, "振分備考", "50");
                    break;
                }
                //重複キーチェック用に固定資産番号＋版数を保持する。
                keys.Add(assetsNo + revision, idxRow);
            }
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            return true;
        }

        /// <summary>
        /// 登録処理
        /// </summary>
        /// <param name="model"></param>
        /// <param name="st"></param>
        private void RegistImpl(L0401Model model, L0401Transaction st)
        {
            L0401Model.L0401Result result = model.Result;
            string assetsNo;
            string revision;
            //トランザクション開始
            var tran = Dao.BeginTrans();
            try
            {
                string userId = Session.GetUser().UserUid;
                //発注振分情報を削除
                st.DeleteDividedOrderInfo(SystemConst.CCN_DEFAULT, model.Query.ORDER_NUM);
                //発注振分情報を追加
                if (model.Result.Table != null && 0 < model.Result.Table.Rows.Count)
                    st.InsertDividedOrderInfo(model.Result.Table.Select(), model.Query.ORDER_NUM, userId, model.ScreenId);
                DataTable updateDt = model.Result.InitialTable.Clone();
                //画面ロード時から振分金額の変更・削除レコードを抽出する。
                foreach (DataRow initRow in model.Result.InitialTable.Rows)
                {
                    assetsNo = StringUtil.ToStr(initRow["ASSETS_NO"]);
                    revision = StringUtil.ToStr(initRow["REVISION"]);
                    string filter = "ASSETS_NO = '" + assetsNo + "' AND REVISION = '" + revision + "'";
                    DataRow[] rows = model.Result.Table.Select(filter);
                    if (rows == null || rows.Length == 0)
                        //削除レコードを更新対象レコードに追加
                        updateDt.ImportRow(initRow);
                    else
                        foreach (DataRow row in rows)
                        {
                            decimal initAmt = StringUtil.ToDecimal(initRow["DIVIDED_AMT"]);
                            decimal amt = StringUtil.ToDecimal(row["DIVIDED_AMT"]);
                            //振替金額の変更レコードを更新対象レコードに追加
                            if (initAmt != amt)
                                updateDt.ImportRow(row);
                        }
                }
                //画面ロード時から追加レコードを抽出する。
                foreach (DataRow row in model.Result.Table.Rows)
                {
                    assetsNo = StringUtil.ToStr(row["ASSETS_NO"]);
                    revision = StringUtil.ToStr(row["REVISION"]);
                    string filter = "ASSETS_NO = '" + assetsNo + "' AND REVISION = '" + revision + "'";
                    DataRow[] initRows = model.Result.InitialTable.Select(filter);
                    //追加レコードを更新対象レコードに追加
                    if (initRows == null || initRows.Length == 0)
                        updateDt.ImportRow(row);
                }
                //更新対象レコードの内容を確定する。
                updateDt.AcceptChanges();
                //更新対象レコードのステータスをチェック(「01:部門修正中」以外はエラー)する。
                for (int idxRow = 0; idxRow < updateDt.Rows.Count; idxRow++)
                {
                    assetsNo = StringUtil.ToStr(updateDt.Rows[idxRow]["ASSETS_NO"]);
                    revision = StringUtil.ToStr(updateDt.Rows[idxRow]["REVISION"]);
                    DataTable checkDt = st.GetAssetsInfo(SystemConst.CCN_DEFAULT, assetsNo, revision);
                    if (checkDt == null || checkDt.Rows.Count == 0)
                    {
                        //固定資産情報が取得できない場合は排他エラー
                        tran.Rollback();
                        SetError("GridEdit", SystemConst.MESSAGE_ID.W0130);
                        return;
                    }
                    else
                    {
                        string status = StringUtil.ToStr(checkDt.Rows[0]["STATUS"]);
                        if (!SystemConst.STATUS.MODYFING.Equals(status))
                        {
                            //ステータスが「01:部門修正中」以外の場合はエラー
                            tran.Rollback();
                            string itemName = string.Format("GridEdit[{0}].ASSETS_NO", updateDt.Rows[idxRow]["ROWKEY"]);
                            StringBuilder appendMsg = new StringBuilder(string.Format("(固定資産番号 = {0}, 版数 = {1})", assetsNo, revision));
                            SetError(itemName, SystemConst.MESSAGE_ID.W1116, appendMsg);
                            return;
                        }
                    }
                }
                //更新対象レコード分、以下の処理を実行する。
                foreach (DataRow updateRow in updateDt.Rows)
                {
                    //固定資産金額を更新する。
                    int updateCount = st.UpdateAssetsInfo(updateRow, model.ScreenId, userId);
                    if (updateCount == 0)
                    {
                        //更新失敗時はロールバックして処理終了
                        tran.Rollback();
                        SetError("GridEdit", SystemConst.MESSAGE_ID.W0130);
                        return;
                    }
                }
                //コミット
                tran.Commit();
                //正常終了のメッセージを設定
                ViewData.SetOnLoadMessage(st.GetMessage(SystemConst.MESSAGE_ID.I0061, model.Result.Table.Rows.Count.ToString()));
            }
            catch (Exception)
            {
                //ロールバック
                if (tran.Connection.State == ConnectionState.Open) tran.Rollback();
                throw;
            }
            finally
            {
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                }
            }
        }

        /// <summary>
        /// 編集部のターゲット文字列から行インデックスを取得する。
        /// </summary>
        /// <param name="target"></param>
        /// <returns></returns>
        private int GetRowIndexFromTarget(string target)
        {
            int result = -1;
            if (string.IsNullOrEmpty(target)) return result;
            //文字列：xxxxx[数字]xxxxxから数字部分のみ切り出す。
            string[] workStrArray = target.Split('[');
            string workStr = string.Empty;
            if (1 < workStrArray.Length)
            {
                workStr = workStrArray[1];
                workStrArray = workStr.Split(']');
                if (0 < workStrArray.Length)
                {
                    workStr = workStrArray[0];
                    if (!string.IsNullOrEmpty(workStr) && !int.TryParse(workStr, out result)) result = -1;
                }
            }
            return result;
        }

        /// <summary>
        /// 編集部の対象行にパラメータで受け取った内容を設定する。
        /// </summary>
        /// <param name="row"></param>
        /// <param name="param"></param>
        private void SetDataRowFromParam(DataRow row, L0401Model.L0401Param param)
        {
            //固定資産番号
            if (!string.IsNullOrEmpty(param.ASSETS_NO))
            {
                row["ASSETS_NO"] = param.ASSETS_NO;
                row["ASSETS_NO_SRC"] = param.ASSETS_NO + param.REVISION;
            }
            //版数
            if (!string.IsNullOrEmpty(param.REVISION))
                row["REVISION"] = param.REVISION;
            //固定資産名
            if (!string.IsNullOrEmpty(param.ASSETS_NAME))
                row["ASSETS_NAME"] = param.ASSETS_NAME;
            //機番
            if (!string.IsNullOrEmpty(param.MODEL_NUMBER))
                row["MODEL_NUMBER"] = param.MODEL_NUMBER;
            //固定資産金額
            if (!string.IsNullOrEmpty(param.AMOUNT))
            {
                int amount = 0;
                int.TryParse(param.AMOUNT, out amount);
                row["AMOUNT"] = amount;
            }
            //稟議決裁番号
            if (!string.IsNullOrEmpty(param.APPROVAL_NO))
                row["APPROVAL_NO"] = param.APPROVAL_NO;
            //枝番
            if (!string.IsNullOrEmpty(param.APPROVAL_BNO))
                row["APPROVAL_BNO"] = param.APPROVAL_BNO;
        }

        /// <summary>
        /// 画面遷移パラメータから固定資産番号、版数を取得する。
        /// </summary>
        /// <param name="param"></param>
        /// <param name="assetsNo"></param>
        /// <param name="revision"></param>
        private void GetAssetsNoFromParam(string param, out string assetsNo, out string revision)
        {
            assetsNo = string.Empty;
            revision = string.Empty;
            if (string.IsNullOrEmpty(param)) return;
            assetsNo = param.Substring(0, 6);
            if (6 < param.Length) revision = param.Substring(6);
            return;
        }

        #endregion

    }
}