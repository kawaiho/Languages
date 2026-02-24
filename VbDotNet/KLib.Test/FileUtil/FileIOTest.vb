Public Class FileIOTest

    Private m_save As String = "テスト文字列１"
    Private m_file As String = TestStart.TEMP_DIRECTORY & "formInfo.txt"

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            '保存するデータ作成
            Dim dict As New Dictionary(Of String, String)

            dict.Add(Me.TextBox1.Name, Me.TextBox1.Text)
            dict.Add(Me.TextBox2.Name, Me.TextBox2.Text)
            dict.Add("m_save", m_save)

            '開始
            Dim c As New KLib.FileUtil.FileIO
            c.DictToFile(dict, m_file)

        Catch ex As Exception
            'その他の例外処理
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Try
            '保存するデータ
            Dim dict As New Dictionary(Of String, String)

            '開始
            Dim c As New KLib.FileUtil.FileIO
            c.DictFromFile(dict, m_file)

            KLib.DebugUtil.Dw.Out(dict)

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

        Try
            Dim c As New KLib.FileUtil.FileIO

            Dim listDef As New List(Of KLib.FileUtil.DefFileOutputSimple)
            Dim def As KLib.FileUtil.DefFileOutputSimple
            Dim contents As New System.Text.StringBuilder

            For i As Integer = 11 To 13

                'インスタンス作成
                def = New KLib.FileUtil.DefFileOutputSimple
                'ファイル名
                def.FileName = "test" & i
                '内容
                For j As Integer = 1 To 5000
                    contents.Append(j)
                Next
                def.Content = contents.ToString

                'リストに追加
                listDef.Add(def)

                contents.Length = 0

            Next

            '出力
            c.OutputToFile(listDef, TestStart.TEMP_DIRECTORY, "txt")

        Catch ex As Exception
            'その他の例外処理
            MessageBox.Show(ex.Message)
        End Try

    End Sub

End Class