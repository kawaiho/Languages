using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 画面項目Controller
    /// </summary>
    public class SetupController : BaseController
    {

        #region メソッド

        public ActionResult Load(SetupModel model, string id)
        {
            return Setup(model, id);
        }

        /// <summary>
        /// 画面設定
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns></returns>
        public ActionResult Setup(SetupModel model, string id)
        {

            LogUtil.MethodStart();
            var trans = new BaseTransaction(Dao);
            switch (model.TargetScreenId)
            {
                case SystemConst.SCREEN_ID.L0101:
                    trans.LoadColumnVisible(model.L0101, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0101);
                    model.editColumns = model.L0101.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0103:
                    trans.LoadColumnVisible(model.L0103, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0103);
                    model.editColumns = model.L0103.GetColumnList(true);
                    break;
                case SystemConst.SCREEN_ID.L0202:
                    trans.LoadColumnVisible(model.L0202, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0202);
                    model.editColumns = model.L0202.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0203:
                    trans.LoadColumnVisible(model.L0203, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0203);
                    model.editColumns = model.L0203.GetColumnList(true);
                    break;
                case SystemConst.SCREEN_ID.L0204:
                    trans.LoadColumnVisible(model.L0204, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0204);
                    model.editColumns = model.L0204.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0301:
                    trans.LoadColumnVisible(model.L0301, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0301);
                    model.editColumns = model.L0301.GetColumnList(true);
                    break;
                case SystemConst.SCREEN_ID.L0302:
                    trans.LoadColumnVisible(model.L0302, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0302);
                    model.editColumns = model.L0302.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0401:
                    trans.LoadColumnVisible(model.L0401, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0401);
                    model.editColumns = model.L0401.GetColumnList(true);
                    break;
                case SystemConst.SCREEN_ID.L0402:
                    trans.LoadColumnVisible(model.L0402, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0402);
                    model.editColumns = model.L0402.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0403:
                    trans.LoadColumnVisible(model.L0403, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0403);
                    model.editColumns = model.L0403.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0404:
                    trans.LoadColumnVisible(model.L0404, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0404);
                    model.editColumns = model.L0404.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0405:
                    trans.LoadColumnVisible(model.L0405, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0405);
                    model.editColumns = model.L0405.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0501:
                    trans.LoadColumnVisible(model.L0501, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0501);
                    model.editColumns = model.L0501.GetColumnList(true);
                    break;
                case SystemConst.SCREEN_ID.L0502:
                    trans.LoadColumnVisible(model.L0502, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0502);
                    model.editColumns = model.L0502.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0503:
                    trans.LoadColumnVisible(model.L0503, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0503);
                    model.editColumns = model.L0503.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0901:
                    trans.LoadColumnVisible(model.L0901, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0901);
                    model.editColumns = model.L0901.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0902:
                    trans.LoadColumnVisible(model.L0902, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0902);
                    model.editColumns = model.L0902.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0903:
                    trans.LoadColumnVisible(model.L0903, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0903);
                    model.editColumns = model.L0903.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0904:
                    trans.LoadColumnVisible(model.L0904, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0904);
                    model.editColumns = model.L0904.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0905:
                    trans.LoadColumnVisible(model.L0905, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0905);
                    model.editColumns = model.L0905.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0906:
                    trans.LoadColumnVisible(model.L0906, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0906);
                    model.editColumns = model.L0906.GetColumnList();
                    break;
                case SystemConst.SCREEN_ID.L0907:
                    trans.LoadColumnVisible(model.L0907, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0907);
                    model.editColumns = model.L0907.GetColumnList();
                    break;
                default:
                    break;
            }
            LogUtil.MethodExit();
            return View("Index", model);
        }

        /// <summary>
        /// 保存
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns></returns>
        public ActionResult Save(SetupModel model)
        {
            SetupTransaction tran = new SetupTransaction(this.Dao);
            switch (model.TargetScreenId)
            {
                case SystemConst.SCREEN_ID.L0101:
                    tran.SaveColumnVisible(model.L0101, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0101);
                    break;
                case SystemConst.SCREEN_ID.L0103:
                    tran.SaveColumnVisible(model.L0103, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0103);
                    break;
                case SystemConst.SCREEN_ID.L0202:
                    tran.SaveColumnVisible(model.L0202, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0202);
                    break;
                case SystemConst.SCREEN_ID.L0203:
                    tran.SaveColumnVisible(model.L0203, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0203);
                    break;
                case SystemConst.SCREEN_ID.L0204:
                    tran.SaveColumnVisible(model.L0204, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0204);
                    break;
                case SystemConst.SCREEN_ID.L0301:
                    tran.SaveColumnVisible(model.L0301, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0301);
                    break;
                case SystemConst.SCREEN_ID.L0302:
                    tran.SaveColumnVisible(model.L0302, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0302);
                    break;
                case SystemConst.SCREEN_ID.L0401:
                    tran.SaveColumnVisible(model.L0401, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0401);
                    break;
                case SystemConst.SCREEN_ID.L0402:
                    tran.SaveColumnVisible(model.L0402, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0402);
                    break;
                case SystemConst.SCREEN_ID.L0403:
                    tran.SaveColumnVisible(model.L0403, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0403);
                    break;
                case SystemConst.SCREEN_ID.L0404:
                    tran.SaveColumnVisible(model.L0404, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0404);
                    break;
                case SystemConst.SCREEN_ID.L0405:
                    tran.SaveColumnVisible(model.L0405, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0405);
                    break;
                case SystemConst.SCREEN_ID.L0501:
                    tran.SaveColumnVisible(model.L0501, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0501);
                    break;
                case SystemConst.SCREEN_ID.L0502:
                    tran.SaveColumnVisible(model.L0502, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0502);
                    break;
                case SystemConst.SCREEN_ID.L0503:
                    tran.SaveColumnVisible(model.L0503, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0503);
                    break;
                case SystemConst.SCREEN_ID.L0901:
                    tran.SaveColumnVisible(model.L0901, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0901);
                    break;
                case SystemConst.SCREEN_ID.L0902:
                    tran.SaveColumnVisible(model.L0902, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0902);
                    break;
                case SystemConst.SCREEN_ID.L0903:
                    tran.SaveColumnVisible(model.L0903, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0903);
                    break;
                case SystemConst.SCREEN_ID.L0904:
                    tran.SaveColumnVisible(model.L0904, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0904);
                    break;
                case SystemConst.SCREEN_ID.L0905:
                    tran.SaveColumnVisible(model.L0905, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0905);
                    break;
                case SystemConst.SCREEN_ID.L0906:
                    tran.SaveColumnVisible(model.L0906, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0906);
                    break;
                case SystemConst.SCREEN_ID.L0907:
                    tran.SaveColumnVisible(model.L0907, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0907);
                    break;
            }
            //自分にバック
            Response.Redirect(string.Format("~/{0}/Back", SystemConst.SCREEN_ID.SETUP));
            return null;
        }

        /// <summary>
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            //ビューで利用するためのデータの準備などをおこなう
            ViewData.GetTopMenu().Buttons.Clear();
            ViewData.GetTopMenu().AddButton("Back", "戻る");
            ViewData.GetTopMenu().AddButton("Save", "保存");
            base.OnActionExecuted(filterContext);
        }

        #endregion

    }
}