Imports System.Reflection

Public Class SerializeTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim ds As New DataSet
        Dim dt1 As New DataTable
        Dim dt2 As New DataTable
        Dim r As DataRow

        '▼データテーブル1
        dt1.TableName = "テーブル１"
        dt1.Columns.Add("教科")
        dt1.Columns.Add("英名")

        '▼データロウ
        r = dt1.NewRow
        r("教科") = "国語"
        r("英名") = "Japanese"
        dt1.Rows.Add(r)

        r = dt1.NewRow
        r("教科") = "数学"
        r("英名") = "Math"
        dt1.Rows.Add(r)

        '▼データテーブル2
        dt2.TableName = "テーブル２"
        dt2.Columns.Add("教科")
        dt2.Columns.Add("点数")

        '▼データロウ
        r = dt2.NewRow
        r("教科") = "国語"
        r("点数") = 100
        dt2.Rows.Add(r)

        r = dt2.NewRow
        r("教科") = "数学"
        r("点数") = 80
        dt2.Rows.Add(r)

        '▼データセット
        ds.Tables.Add(dt1)
        ds.Tables.Add(dt2)

        Dim c As New KLib.FileUtil.Serialize

        Try
            '絶対パスのテスト
            c.SerializeDataSet(ds, TestStart.TEMP_DIRECTORY & "serDS.txt")
            '相対パスのテスト
            'c.SerializeDataSet(ds, "serDS.txt")

        Catch ex As Exception
            'その他の例外処理
            MessageBox.Show(ex.Message)

        End Try

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim ds As New DataSet
        Dim c As New KLib.FileUtil.Serialize

        Try
            '絶対パスのテスト
            c.DeSerializeDataSet(ds, TestStart.TEMP_DIRECTORY & "serDS.txt")
            '相対パスのテスト
            'c.DeSerializeDataSet(ds, "serDS2.txt")

            'データの確認
            KLib.DebugUtil.Dw.Out(ds)

        Catch ex1 As System.IO.FileNotFoundException
            'ファイルが見つからなかった場合の処理
            Console.WriteLine("ファイルが無い")

        Catch ex2 As System.IO.DirectoryNotFoundException
            'ディレクトリが見つからなかった場合の処理
            Console.WriteLine("ディレクトリが無い")

        Catch ex As Exception
            'その他の例外処理
            MessageBox.Show(ex.Message)

        End Try

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Dim dt As New DataTable
        Dim r As DataRow

        '▼データテーブル
        dt.TableName = "テーブル１"
        dt.Columns.Add("教科")
        dt.Columns.Add("英名")

        '▼データロウ
        r = dt.NewRow
        r("教科") = "国語"
        r("英名") = "Japanese"
        dt.Rows.Add(r)

        r = dt.NewRow
        r("教科") = "数学"
        r("英名") = "Math"
        dt.Rows.Add(r)

        Dim c As New KLib.FileUtil.Serialize

        Try
            '絶対パスのテスト
            c.SerializeDataTable(dt, TestStart.TEMP_DIRECTORY & "serDT.txt")
            '相対パスのテスト
            'c.SerializeDataTable(dt, "serDT.txt")

        Catch ex As Exception
            'その他の例外処理
            MessageBox.Show(ex.Message)

        End Try

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        Dim dt As New DataTable
        Dim c As New KLib.FileUtil.Serialize

        Try
            '絶対パスのテスト
            c.DeSerializeDataTable(dt, TestStart.TEMP_DIRECTORY & "serDT.txt")
            '相対パスのテスト
            'c.DeSerializeDataTable(dt, "serDT.txt")

            'データの確認
            KLib.DebugUtil.Dw.Out(dt)

        Catch ex1 As System.IO.FileNotFoundException
            'ファイルが見つからなかった場合の処理
            Console.WriteLine("ファイルが無い")

        Catch ex2 As System.IO.DirectoryNotFoundException
            'ディレクトリが見つからなかった場合の処理
            Console.WriteLine("ディレクトリが無い")

        Catch ex As Exception
            'その他の例外処理
            MessageBox.Show(ex.Message)

        End Try

    End Sub

    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click

        Dim st As String = "test"

        Dim c As New KLib.FileUtil.Serialize

        Try
            '相対パスのテスト
            'c.SerializeString(st, "Temp\serString2.txt")
            '絶対パスのテスト
            'c.SerializeString(st, "C:\Kawai\Temp\pw.txt")
            c.SerializeString(st, TestStart.TEMP_DIRECTORY & "pw.txt")

        Catch ex As Exception
            'その他の例外処理
            Console.WriteLine(ex.Message)

        End Try

    End Sub

    Private Sub Button6_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button6.Click

        Dim st As String = String.Empty
        Dim c As New KLib.FileUtil.Serialize

        Try
            '絶対パスのテスト
            c.DeSerializeString(st, TestStart.TEMP_DIRECTORY & "pw.txt")
            'c.DeSerializeString(st, "C:\Kawai\Temp\pw.txt")

            '相対パスのテスト
            'c.DeSerializeString(st, "serString.txt")

            Console.WriteLine(st)

        Catch ex1 As System.IO.FileNotFoundException
            'ファイルが見つからなかった場合の処理
            Console.WriteLine("ファイルが無い")

        Catch ex2 As System.IO.DirectoryNotFoundException
            'ディレクトリが見つからなかった場合の処理
            Console.WriteLine("ディレクトリが無い")

        Catch ex As Exception
            'その他の例外処理
            MessageBox.Show(ex.Message)

        End Try

    End Sub

End Class
