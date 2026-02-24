Imports Entity
Imports Basis

Public Class TempTableLogic

    ''' <summary>
    ''' テスト前準備処理
    ''' </summary>
    ''' <returns></returns>
    Public Function PrepareForTest() As Boolean
        Dim cnt As Integer
        Using baseDA As New BaseSQLDataAccess
            Try
                baseDA.Connect()
                Dim dao As New TempTableDao(baseDA)
                If Not dao.ExistsTable("TEMP_TABLE") Then
                    cnt = dao.CreateTempTable()
                Else
                    dao.DeleteTempTable()
                End If
            Finally
                baseDA.Disconnect()
            End Try
        End Using

        Return True
    End Function

    ''' <summary>
    ''' テスト後処理
    ''' </summary>
    ''' <returns></returns>
    Public Function CleanAfterTest() As Boolean
        Dim cnt As Integer
        Using baseDA As New BaseSQLDataAccess
            Try
                baseDA.Connect()

                Dim dao As New TempTableDao(baseDA)
                cnt = dao.DropTempTable("TEMP_TABLE")
            Finally
                baseDA.Disconnect()
            End Try
        End Using

        Return True
    End Function

    ''' <summary>
    ''' SQLサーバー抽出ロジック
    ''' </summary>
    ''' <param name="isError"></param>
    ''' <returns></returns>
    ''' <remarks>
    ''' 
    ''' </remarks>
    Public Function ExecDML(isError As Boolean) As Boolean
        Dim delCnt, insCnt, updCnt As Integer
        Dim list As List(Of TempTable)
        Dim row As New TempTable

        Using baseDA As New BaseSQLDataAccess
            Dim dao As New TempTableDao(baseDA)

            baseDA.Connect()
            baseDA.BeginTran()

            If isError Then
                Throw New Exception("例外エラーのテスト")
            End If

            '全件削除
            delCnt = dao.DeleteTempTable()
            list = dao.SelectTempTable()
            If list.Count <> 0 Then
                Throw New Exception("削除処理で想定外のエラーが発生しました。")
            End If

            '１０件作成
            For i As Integer = 1 To 10
                row = New TempTable
                row.ColSeq = i
                row.ColSeqSub = 1
                insCnt += dao.InsertTempTable(row)
            Next

            list = dao.SelectTempTable()
            If list.Count <> 10 Then
                Throw New Exception("挿入処理で想定外のエラーが発生しました。")
            End If

            '１０件更新
            Dim j As Integer = 1
            list.ForEach(Function(r)
                             row = r

                             If j = 1 Then
                                 row.ColInt = Nothing
                                 row.ColNumeric = Nothing
                                 row.ColFloat = Nothing
                                 row.ColChar = Nothing
                                 row.ColVarchar = Nothing
                                 row.ColNvarchar = Nothing
                                 row.ColDate = Nothing
                             ElseIf (j = 2) Then
                                 row.ColInt = j
                                 row.ColNumeric = j / 10
                                 row.ColFloat = j / 5
                                 row.ColChar = "c" + j.ToString
                                 row.ColVarchar = "v" + j.ToString
                                 row.ColNvarchar = "あ" + j.ToString
                                 row.ColDate = DateTime.Now.Date
                             ElseIf (j = 3) Then
                                 row.ColInt = 0
                                 row.ColNumeric = 0
                                 row.ColFloat = 0
                                 row.ColChar = ""
                                 row.ColVarchar = ""
                                 row.ColNvarchar = ""
                                 row.ColDate = DateTime.MaxValue
                             End If

                             updCnt += dao.UpdateTempTable(row)
                             j += 1
                             Return updCnt
                         End Function)

            list = dao.SelectTempTable(New TempTable)
            If list.Count <> 10 Then
                Throw New Exception("更新処理で想定外のエラーが発生しました。")
            End If

            baseDA.Commit()
        End Using

        Return True
    End Function

End Class
