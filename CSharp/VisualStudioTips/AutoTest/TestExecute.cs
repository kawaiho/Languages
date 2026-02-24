using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using AutoTestTarget;

namespace AutoTest
{
    [TestClass]
    public class TestExecute
    {
        private TestContext testContextInstance;

        /// <summary>
        ///現在のテストの実行についての情報および機能を
        ///提供するテスト コンテキストを取得または設定します。
        ///</summary>
        public TestContext TestContext
        {
            get
            {
                return testContextInstance;
            }
            set
            {
                testContextInstance = value;
            }
        }

        //---------------------------------------------------------------------
        // private static メソッドのテスト
        //---------------------------------------------------------------------
        [TestMethod]
        public void GreetTest()
        {
            PrivateType type = new PrivateType(typeof(AutoTestTarget.StaticMethod));

            // テストを実行する（メソッド名、引数を渡す）
            string res = type.InvokeStatic("greet", "World").ToString();

            // 実行結果を判別する
            Assert.AreEqual(res, "Hello World");
        }

        [TestMethod]
        public void GreetTest_NG()
        {
            PrivateType type = new PrivateType(typeof(AutoTestTarget.StaticMethod));

            //[ テストを実行し、実行結果を判別する ]
            Assert.AreEqual(type.InvokeStatic("greet", "ワールド").ToString(), "Hello World");
        }

        //---------------------------------------------------------------------
        // csvファイル（引数、期待値を保持）を読み込んで、private static メソッドのテスト
        //---------------------------------------------------------------------
        [TestMethod]
        [DataSource("Microsoft.VisualStudio.TestTools.DataSource.CSV", @"..\\..\\TestData\\GreetTest.csv", "GreetTest#csv", DataAccessMethod.Sequential)]
        public void GreetTest_CSV()
        {
            // ※csvファイルは文字コードがsjisでないと先頭列が読み込まれなかった


            //[ CSVの値を詰め替える ]
            string callName = TestContext.DataRow["callName"].ToString();
            string result = TestContext.DataRow["result"].ToString();

            PrivateType type = new PrivateType(typeof(AutoTestTarget.StaticMethod));

            // テストを実行する（メソッド名、引数を渡す）
            string res = type.InvokeStatic("greet", callName).ToString();

            // 実行結果を判別する
            Assert.AreEqual(res, result);
        }

        //---------------------------------------------------------------------
        // public メソッドのテスト
        //---------------------------------------------------------------------
        [TestMethod]
        public void AddTest()
        {
            // 普通にインスタンスを作成して実行
            AutoTestTarget.PublicMethod c = new AutoTestTarget.PublicMethod();
            int res = c.Add(1, 3);

            // 実行結果を判別する
            Assert.AreEqual(res, 4);
        }

        [TestMethod]
        public void AddTest_NG()
        {
            // 普通にインスタンスを作成して実行
            AutoTestTarget.PublicMethod c = new AutoTestTarget.PublicMethod();
            int res = c.Add(1, 3);

            // 実行結果を判別する
            Assert.AreEqual(res, 5);
        }

    }
}
