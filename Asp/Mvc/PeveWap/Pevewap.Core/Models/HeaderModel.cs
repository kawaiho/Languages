using System.Collections.Generic;

namespace Pevewap.Core.Models
{
    /// <summary>
    /// トップメニューモデル
    /// </summary>
    public class TopMenuModel
    {

        #region クラス

        /// <summary>
        /// メニューボタンモデル
        /// </summary>
        public class MenuButtonModel
        {

            /// <summary>
            /// アクション
            /// </summary>
            public string Action { get; set; }
            
            /// <summary>
            /// タイトル
            /// </summary>
            public string Title { get; set; }
            
            /// <summary>
            /// テーマ
            /// </summary>
            public string Theme { get; set; }
            
            /// <summary>
            /// 無効
            /// </summary>
            public bool Disabled { get; set; }

        }

        #endregion

        #region プロパティ

        /// <summary>
        /// 経理用　メニューボタン
        /// </summary>
        public List<MenuButtonModel> KeiriButtons { get; set; }

        /// <summary>
        /// 部門用　メニューボタン
        /// </summary>
        public List<MenuButtonModel> BumonButtons { get; set; }

        /// <summary>
        ///　一般ユーザ　メニューボタン
        /// </summary>
        public List<MenuButtonModel> Buttons { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public TopMenuModel()
        {
            this.Buttons = new List<  MenuButtonModel>();
            this.BumonButtons = new List<MenuButtonModel>();
            this.KeiriButtons = new List<MenuButtonModel>();
        }

        #endregion

        #region メソッド

        /// <summary>
        /// 一般ユーザ　メニューボタンを追加する
        /// </summary>
        /// <param name="action"></param>
        /// <param name="title"></param>
        /// <param name="disabled"></param>
        /// <param name="theme"></param>
        public void AddButton(string action, string title, bool disabled = false, string theme = "default")
        {
            var button = new MenuButtonModel()
            {
                Action = action ,
                Title = title,
                Disabled = disabled,
                Theme = theme
            };
            this.Buttons.Add( button);

        }

        /// <summary>
        /// 部門用メニューボタンを追加する。
        /// </summary>
        /// <param name="action"></param>
        /// <param name="title"></param>
        /// <param name="disabled"></param>
        /// <param name="theme"></param>
        public void AddBumonButton(string action, string title, bool disabled = false, string theme = "default")
        {
            var button = new MenuButtonModel()
            {
                Action = action,
                Title = title,
                Disabled = disabled,
                Theme = theme
            };
            this.BumonButtons.Add(button);

        }

        /// <summary>
        /// 経理用メニューボタンを追加する
        /// </summary>
        /// <param name="action"></param>
        /// <param name="title"></param>
        /// <param name="disabled"></param>
        /// <param name="theme"></param>
        public void AddKeiriButton(string action, string title, bool disabled = false, string theme = "default")
        {
            var button = new MenuButtonModel()
            {
                Action = action,
                Title = title,
                Disabled = disabled,
                Theme = theme
            };
            this.KeiriButtons.Add( button);
        }

        #endregion

    }
}