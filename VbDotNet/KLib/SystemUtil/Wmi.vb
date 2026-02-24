Imports System.Management

Namespace SystemUtil

    ''' <summary>
    ''' WMIの情報を保持する
    ''' </summary>
    Public Class WmiInfo

        Public colNo As Integer
        Public subNo As Integer
        Public propName As String = String.Empty
        Public objValue As String = String.Empty

    End Class

    ''' <summary>
    ''' WMI(Windows Management Instrumentation)を利用するクラス
    ''' </summary>
    ''' <remarks>
    ''' WMIとはシステム、デバイス、アプリケーションに関する管理情報と管理イベントへのアクセスを行う事ができる
    ''' </remarks>
    Public Class Wmi

#Region "Public Method"

        ''' <summary>
        ''' WMIの指定クラス・プロパティのオブジェクト情報を取得
        ''' </summary>
        ''' <param name="cName">クラス名（ManagementClassのクラス名一覧.txtを参照）</param>
        ''' <param name="arrProp">プロパティ名（なしの場合は全てのプロパティが対象になる</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetWmiInfo(ByVal cName As String, Optional ByVal arrProp As List(Of String) = Nothing) As List(Of WmiInfo)

            If arrProp Is Nothing Then
                arrProp = New List(Of String)
            End If

            '全て取得する場合
            'Dim c As New UseWmi
            'Dim wmi As List(Of Wmi) = c.GetWmi("Win32_GroupUser", New List(Of String))
            'For i As Integer = 0 To wmi.Count - 1
            '    Console.WriteLine(Format(wmi(i).colNo, "00") & ":" & Format(wmi(i).subNo, "000") & ":" & wmi(i).propName & ":" & wmi(i).objValue)
            'Next

            Dim MgrClass As New ManagementClass(cName)
            Dim MgrCollection1 As ManagementObjectCollection = MgrClass.GetInstances()
            Dim MgrObj1 As New ManagementObject
            Dim rtnWmi As New List(Of WmiInfo)

            'Return rtnWmi

            '指定クラスのプロパティを取得
            If arrProp.Count = 0 Then
                For Each MgrObj1 In MgrCollection1
                    For Each Prop As PropertyData In MgrObj1.Properties()
                        arrProp.Add(Prop.Name)
                    Next
                    '1回だけプロパティを取得すれば良いので、強制的にループを抜ける
                    Exit For
                Next
            End If

            MgrObj1.Dispose()
            MgrCollection1.Dispose()

            'クラス名とプロパティ名でデータを取得
            Dim strName As String = String.Empty
            Dim MgrCollection2 As ManagementObjectCollection = MgrClass.GetInstances()
            Dim MgrObj2 As New ManagementObject
            Dim tempWmi As WmiInfo = Nothing
            Dim colNo As Integer = 1
            Dim subNo As Integer = 1

            For Each MgrObj2 In MgrCollection2
                For i As Integer = 0 To arrProp.Count - 1
                    tempWmi = New WmiInfo
                    tempWmi.colNo = colNo
                    tempWmi.subNo = subNo
                    tempWmi.propName = arrProp(i)

                    Try
                        tempWmi.objValue = MgrObj2.Properties(arrProp(i)).Value.ToString()
                        rtnWmi.Add(tempWmi)

                    Catch ex1 As System.NullReferenceException
                        tempWmi.objValue = "NoData"
                        rtnWmi.Add(tempWmi)
                    Catch ex As Exception
                        Console.WriteLine("例外エラー発生：" & ex.Message())
                    End Try

                    subNo += 1

                Next

                colNo += 1
                subNo = 1

            Next

            MgrObj2.Dispose()
            MgrCollection2.Dispose()
            MgrClass.Dispose()

            Return rtnWmi

        End Function

        ''' <summary>
        ''' 管理者権限を持つユーザー（adminユーザー）を取得する
        ''' </summary>
        ''' <returns>ユーザー名</returns>
        ''' <remarks>
        ''' 検索した結果の最初のユーザー名を返す。
        ''' 取得できなかった場合は、空文字を返す。
        ''' </remarks>
        Public Function GetAdminUser() As String

            ' ドメインとユーザを指定して所属するグループを取得するクエリー
            Dim s As String = [String].Format("select * from Win32_GroupUser where " + "GroupComponent=""Win32_Account.Domain='{0}',Name='{1}'""", Environment.UserDomainName, "Administrators")

            Console.WriteLine(s)

            ' クエリーの実行
            Dim query As New SelectQuery(s)
            Dim ms As New ManagementObjectSearcher(query)

            Dim mo As ManagementObject
            For Each mo In ms.Get()
                ' グループのパスを取得する
                Dim path As String = mo("PartComponent").ToString()
                ' パスからグループオブジェクトを作成
                Dim go As New ManagementObject(path)
                ' グループの名前を取得
                If Not go("Name").Equals("Administrator") Then
                    Return go("Name").ToString()
                End If
            Next mo

            Return ""

        End Function

#End Region

#Region "デバッグ用 Method"

        Public Sub Console_Wmi(ByVal list As List(Of WmiInfo))

            For i As Integer = 0 To list.Count - 1

            Next

            Console.WriteLine("colNo,subNo,propName,objValue")

            For Each wmi As WmiInfo In list

                Console.Write(wmi.colNo & ",")
                Console.Write(wmi.subNo & ",")
                Console.Write(wmi.propName & ",")
                Console.Write(wmi.objValue)

                Console.WriteLine()
            Next
        End Sub

#End Region

    End Class

End Namespace
