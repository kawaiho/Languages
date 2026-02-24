Imports System.Reflection
Imports System.Windows.Forms
Imports System.Xml.Serialization
Imports System.IO.Path

Namespace Meta

    Public Class Reflection

        '■列挙型
        Enum 種類
            オブジェクト
            メンバー
            メソッド
        End Enum

        '■パスなど
        Private _Assembly As [Assembly]
        Private _RootPath As String = String.Empty
        Private _AppPath As String = String.Empty
        Private _NameSpaces As New List(Of String)

        '■フォルダ名
        Private Const TEXT_DIR_NAME As String = "テキストファイル"
        Private Const CSV_DIR_NAME As String = "ＣＳＶファイル"
        Private Const MEMBERS_DIR_NAME As String = "メンバ"
        Private Const METHODS_DIR_NAME As String = "メソッド"

        '■ファイル名
        Private Const NAMESPACE_FILE_NAME As String = "NameSpace一覧.txt"
        Private Const OBJECT_FILE_NAME As String = "_オブジェクト一覧.txt"
        Private Const CSV_MEMBERS_FILE_NAME As String = "CSV_AllMembers.txt"
        Private Const CSV_METHODS_FILE_NAME As String = "CSV_AllMethods.txt"
        Private Const CSV_OBJECTS_FILE_NAME As String = "CSV_AllObjects.txt"

        '■以下使用する方で代入する

        '出力先フォルダのルートパス
        WriteOnly Property RootPath() As String
            Set(ByVal value As String)
                _RootPath = value
            End Set
        End Property

        '出力する対象オブジェクトの名前空間
        WriteOnly Property NameSpaces() As List(Of String)
            Set(ByVal value As List(Of String))
                _NameSpaces = value
            End Set
        End Property

        'ファイル名を指定してアセンブリを読み込む
        WriteOnly Property Assembly() As [Assembly]
            Set(ByVal value As [Assembly])
                _Assembly = value
            End Set
        End Property

        Public Sub MainRun()

            'ファイルパス
            Dim nameSpacePath As String = String.Empty
            Dim textFilePath As String = String.Empty
            Dim csvFilePath As String = String.Empty
            Dim membersFilePath As String = String.Empty
            Dim methodsFilePath As String = String.Empty

            'ファイル名
            Dim namespacesFileName As String = String.Empty
            Dim objectsFileName As String = String.Empty
            Dim membersFileName As String = String.Empty
            Dim methodsFileName As String = String.Empty
            Dim csvObjectsFileName As String = String.Empty
            Dim csvMembersFileName As String = String.Empty
            Dim csvMethodsFileName As String = String.Empty

            '生成データ格納
            Dim listNameSpaces As List(Of String)
            Dim defObjects As List(Of DefObject)
            Dim defMembers As List(Of DefMember)
            Dim defMethods As List(Of DefMethod)

            '使用するクラス
            Dim dir As New FileUtil.Directory
            Dim rep As New Util.String.Repetition


            'アセンブリで定義されている型をすべて取得する
            Dim ts As Type() = _Assembly.GetTypes()
            '型の情報を表示する
            Dim t As Type

            '出力先のディレクトリ・サブディレクトリを削除
            dir.Delete(_RootPath, True)

            '■名前空間リスト
            'データ取得
            listNameSpaces = GetNamespaces(_Assembly)

            'フォルダの作成
            dir.Create(_RootPath)

            '出力
            namespacesFileName = Combine(_RootPath, NAMESPACE_FILE_NAME)
            OutputNamespaceListByStream(listNameSpaces, namespacesFileName)

            '■オブジェクト（クラス）リスト
            'データ取得
            defObjects = New List(Of DefObject)
            Dim defObject As DefObject

            For Each t In ts

                '処理対象の名前空間でないなら次へ
                If _NameSpaces.IndexOf(t.Namespace) = -1 Then
                    Continue For
                End If

                defObject = GetObject(t)
                defObjects.Add(defObject)

            Next

            '出力

            '○全ての名前空間を同じファイルに出力する場合
            'OutputObjectsListByStream(defObjects, objectsFileName)

            '○分ける場合
            For Each obj As DefObject In defObjects
                'パスの設定
                nameSpacePath = Combine(_RootPath, obj.sNamespace)
                'フォルダの作成
                dir.Create(nameSpacePath)

                objectsFileName = Combine(nameSpacePath, obj.sNamespace & OBJECT_FILE_NAME)
                OutputObjectListByStream(obj, objectsFileName)
            Next

            '同アセンブリ内でクラスの数分をループする
            '同じ名前空間が一続きで現れる訳ではない為注意（前に出た名前空間が後から出たりする）
            For Each t In ts

                '処理対象の名前空間でないなら次へ
                If _NameSpaces.IndexOf(t.Namespace) = -1 Then
                    Continue For
                End If

                'パスの設定
                nameSpacePath = Combine(_RootPath, t.Namespace)
                textFilePath = Combine(nameSpacePath, TEXT_DIR_NAME)
                membersFilePath = Combine(textFilePath, MEMBERS_DIR_NAME)
                methodsFilePath = Combine(textFilePath, METHODS_DIR_NAME)
                csvFilePath = Combine(nameSpacePath, CSV_DIR_NAME)

                'フォルダの作成
                dir.Create(textFilePath)
                dir.Create(membersFilePath)
                dir.Create(methodsFilePath)
                dir.Create(csvFilePath)

                'データの生成
                defMembers = GetMembers(t)
                defMethods = GetMethods(t)

                'テキストファイル出力
                membersFileName = t.Name & "_メンバ.txt"
                methodsFileName = t.Name & "_メソッド.txt"
                OutputMembersListByStream(defMembers, Combine(membersFilePath, membersFileName))
                OutputMethodListByStream(defMethods, Combine(methodsFilePath, methodsFileName))

                'ＣＳＶファイル出力
                csvObjectsFileName = Combine(csvFilePath, t.Name & "_Objects.txt")
                csvMembersFileName = Combine(csvFilePath, t.Name & "_Members.txt")
                csvMethodsFileName = Combine(csvFilePath, t.Name & "_Methods.txt")

                OutputToCsv(種類.オブジェクト, defObjects, csvObjectsFileName)
                OutputToCsv(種類.メンバー, defMembers, csvMembersFileName)
                OutputToCsv(種類.メソッド, defMethods, csvMethodsFileName)

            Next t

        End Sub

#Region "作成"

        '名前空間リスト
        Public Function GetNamespaces(ByVal a As [Assembly]) As List(Of String)

            'アセンブリで定義されている型をすべて取得する
            Dim ts As Type() = a.GetTypes()
            Dim list As New List(Of String)

            '型の情報を表示する
            Dim t As Type
            For Each t In ts
                list.Add(t.Namespace)
            Next

            Dim c As New Util.String.Repetition
            Return c.Remove(list)

        End Function

        'オブジェクト（クラス）
        Public Function GetObject(ByVal t As Type) As DefObject

            Dim obj As New DefObject

            obj.Name = t.Name
            obj.sNamespace = t.Namespace
            obj.FullName = t.FullName
            obj.DeclaringType = t.DeclaringType
            obj.BaseType = t.BaseType
            obj.Attributes = t.Attributes

            Return obj

        End Function

        'オブジェクト（クラス）リスト
        Public Function GetObject2(ByVal a As [Assembly]) As List(Of DefObject)

            'アセンブリで定義されている型をすべて取得する
            Dim ts As Type() = a.GetTypes()
            Dim t As Type

            Dim objects As New List(Of DefObject)

            'オブジェクト(クラス)の件数分ループする

            For Each t In ts

                Dim obj As New DefObject
                obj.Name = t.Name
                obj.sNamespace = t.Namespace
                obj.FullName = t.FullName
                obj.DeclaringType = t.DeclaringType
                obj.BaseType = t.BaseType
                obj.Attributes = t.Attributes
                objects.Add(obj)

            Next

            Return objects

        End Function

        'メンバリスト
        Public Function GetMembers(ByVal t As Type) As List(Of DefMember)

            Dim defMembers As New List(Of DefMember)

            'メンバを取得する
            Dim members As MemberInfo() = t.GetMembers( _
                BindingFlags.Public Or BindingFlags.NonPublic Or _
                BindingFlags.Instance Or BindingFlags.Static Or _
                BindingFlags.DeclaredOnly)

            For Each m As MemberInfo In members

                Dim mem As New DefMember

                mem.ObjectName = t.Name
                mem.MemberType = m.MemberType
                mem.Name = m.Name

                defMembers.Add(mem)

            Next

            Return defMembers

        End Function

        'メソッドリスト
        Public Function GetMethods(ByVal t As Type) As List(Of DefMethod)

            Dim defMethods As New List(Of DefMethod)
            Dim met As New DefMethod

            'メソッドの一覧を取得する
            Dim methods As MethodInfo() = t.GetMethods( _
                BindingFlags.Public Or BindingFlags.NonPublic Or _
                BindingFlags.Instance Or BindingFlags.Static)

            For Each m As MethodInfo In methods

                If m.Name = "GetCancelDataList" Then
                    Console.Write("")
                End If

                '特別な名前のメソッドは表示しない
                If m.IsSpecialName Then
                    Continue For
                End If

                'フォームでないクラス
                If m.Name.Equals("GetType") Then
                    Exit For
                End If

                'フォームクラス
                If m.Name.Equals("OnVisibleChanged") Then
                    Exit For
                End If

                met.ObjectName = t.Name

                'アクセシビリティを表示
                'ここではIs...プロパティを使っているが、
                'Attributesプロパティを調べても同じ
                If m.IsPublic Then
                    met.Accessibility += "public"
                End If
                If m.IsPrivate Then
                    met.Accessibility += "private"
                End If
                If m.IsAssembly Then
                    met.Accessibility += "internal"
                End If
                If m.IsFamily Then
                    met.Accessibility += "protected"
                End If
                If m.IsFamilyOrAssembly Then
                    met.Accessibility += "internal protected"
                End If

                'その他修飾子を表示
                If m.IsStatic Then
                    met.Accessibility2 += "static"
                End If
                If m.IsAbstract Then
                    met.Accessibility2 += "abstract"
                ElseIf m.IsVirtual Then
                    met.Accessibility2 += "virtual"
                Else
                    met.Accessibility2 += ""
                End If

                '戻り値を表示
                If m.ReturnType.Equals(Type.GetType("System.Void")) Then
                    met.ReturnValue += "void"
                Else
                    ' 省略名を使用する
                    'met.ReturnValue += m.ReturnType.ToString()
                    met.ReturnValue += m.ReturnType.Name
                End If

                'メソッド名を表示
                met.Name = m.Name

                'パラメータを表示
                Dim prms As ParameterInfo() = m.GetParameters()
                ReDim met.ParameterName(prms.Length - 1)
                ReDim met.ParameterType(prms.Length - 1)

                For i As Integer = 0 To prms.Length - 1
                    Dim p As ParameterInfo = prms(i)
                    'met.Parameters += (p.ParameterType.ToString() + " " + p.Name)

                    'If prms.Length - 1 > i Then
                    '    met.Parameters += ", "
                    'End If

                    met.ParameterName(i) = (p.Name)
                    ' 省略名を使用する
                    'met.ParameterType(i) = (p.ParameterType.ToString())
                    met.ParameterType(i) = (p.ParameterType.Name)

                Next

                defMethods.Add(met)

                DefMethodsClear(met)

                'ContinueForEach1:
            Next

            Return defMethods

        End Function

#End Region

#Region "出力(StreamWriter)"

        '名前空間リスト出力
        Public Sub OutputNamespaceListByStream(ByVal names As List(Of String), ByVal fileName As String)

            Dim objWriter As New IO.StreamWriter(fileName)

            For Each name As String In names
                objWriter.WriteLine("名前空間:{0}", name)
            Next

            objWriter.Close()

        End Sub

        'オブジェクト一覧出力
        Public Sub OutputObjectListByStream(ByVal defObject As DefObject, ByVal fileName As String)

            '追加していく
            Dim objWriter As New IO.StreamWriter(fileName, True)

            objWriter.WriteLine("名前:{0}", defObject.Name)
            objWriter.WriteLine("名前空間:{0}", defObject.sNamespace)
            objWriter.WriteLine("完全限定名:{0}", defObject.FullName)
            objWriter.WriteLine("このメンバを宣言するクラス:{0}", defObject.DeclaringType)
            objWriter.WriteLine("直接の継承元:{0}", defObject.BaseType)
            objWriter.WriteLine("属性:{0}", defObject.Attributes)
            objWriter.WriteLine()

            objWriter.Close()

        End Sub

        Public Sub OutputObjectsListByStream(ByVal objects As List(Of DefObject), ByVal fileName As String)

            Dim objWriter As New IO.StreamWriter(fileName)

            For Each obj As DefObject In objects
                objWriter.WriteLine("名前:{0}", obj.Name)
                objWriter.WriteLine("名前空間:{0}", obj.sNamespace)
                objWriter.WriteLine("完全限定名:{0}", obj.FullName)
                objWriter.WriteLine("このメンバを宣言するクラス:{0}", obj.DeclaringType)
                objWriter.WriteLine("直接の継承元:{0}", obj.BaseType)
                objWriter.WriteLine("属性:{0}", obj.Attributes)
                objWriter.WriteLine()
            Next

            objWriter.Close()

        End Sub

        'メンバ一覧出力
        Public Sub OutputMembersListByStream(ByVal defMembers As List(Of DefMember), ByVal fileName As String)

            Dim memWriter As New IO.StreamWriter(fileName)

            'メンバの型と、名前を表示する
            For Each m As DefMember In defMembers
                memWriter.WriteLine("{0} - {1}", m.MemberType, m.Name)
            Next

            memWriter.Close()

        End Sub

        'メソッド一覧出力
        Public Sub OutputMethodListByStream(ByVal defMethods As List(Of DefMethod), ByVal fileName As String)

            Dim memWriter As New IO.StreamWriter(fileName)

            'メンバの型と、名前を表示する
            For Each m As DefMethod In defMethods

                'アクセシビリティを表示
                memWriter.Write(m.Accessibility)
                memWriter.Write(" ")

                'その他修飾子を表示
                If Not m.Accessibility2.Equals("") Then
                    memWriter.Write(m.Accessibility2)
                    memWriter.Write(" ")
                End If

                '戻り値を表示
                memWriter.Write(m.ReturnValue)
                memWriter.Write(" ")

                'メソッド名を表示
                memWriter.Write(m.Name)

                'パラメータを表示
                'Dim prms As ParameterInfo() = m.Parameters
                memWriter.Write("(")

                For i As Integer = 0 To m.ParameterName.Length - 1
                    memWriter.Write((m.ParameterType.ToString()))
                    memWriter.Write((" " + m.Name))
                    If m.ParameterName.Length - 1 > i Then
                        memWriter.Write(", ")
                    End If
                Next

                memWriter.Write(")")

                memWriter.WriteLine()

            Next

            memWriter.Close()

        End Sub

        '出力(CSV)
        Public Sub OutputToCsv(ByVal kb As 種類, ByVal objects As Object, ByVal fileName As String)

            Dim csvWriter As New IO.StreamWriter(fileName)

            Select Case kb
                Case 種類.オブジェクト

                    Dim defObjects As List(Of DefObject) = DirectCast(objects, List(Of DefObject))
                    'Dim csvObjWriter As New IO.StreamWriter(csvDir & CSV_OBJECTS_FILE_NAME)

                    'csvヘッダー
                    csvWriter.Write("名前")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("名前空間")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("完全限定名")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("このメンバを宣言するクラス")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("直接の継承元")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("属性")
                    csvWriter.WriteLine("")

                    For i As Integer = 0 To defObjects.Count - 1
                        csvWriter.Write("{0}", defObjects(i).Name)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defObjects(i).sNamespace)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defObjects(i).FullName)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defObjects(i).DeclaringType)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defObjects(i).BaseType)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defObjects(i).Attributes)
                        csvWriter.WriteLine("")
                    Next

                    csvWriter.Close()

                Case 種類.メンバー

                    Dim defMembers As List(Of DefMember) = DirectCast(objects, List(Of DefMember))
                    'Dim csvMemWriter As New IO.StreamWriter(csvDir & CSV_MEMBERS_FILE_NAME)

                    'csvヘッダー
                    csvWriter.Write("オブジェクト名")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("メンバータイプ")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("メンバー名")
                    csvWriter.WriteLine("")

                    For i As Integer = 0 To defMembers.Count - 1
                        csvWriter.Write("{0}", defMembers(i).ObjectName)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defMembers(i).MemberType)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defMembers(i).Name)
                        csvWriter.WriteLine("")
                    Next

                    csvWriter.Close()

                Case 種類.メソッド

                    Dim defMethods As List(Of DefMethod) = DirectCast(objects, List(Of DefMethod))
                    'Dim csvMetWriter As New IO.StreamWriter(csvDir & CSV_METHODS_FILE_NAME)

                    'csvヘッダー
                    csvWriter.Write("オブジェクト名")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("アクセシビリティ")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("その他のアクセシビリティ")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("戻り値")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("メソッド名")
                    csvWriter.Write(vbTab)
                    csvWriter.Write("引数")
                    csvWriter.WriteLine("")

                    Dim p As New System.Text.StringBuilder

                    For i As Integer = 0 To defMethods.Count - 1

                        If defMethods(i).Name = "GetCancelDataList" Then
                            Console.Write("")
                        End If

                        csvWriter.Write("{0}", defMethods(i).ObjectName)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defMethods(i).Accessibility)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defMethods(i).Accessibility2)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defMethods(i).ReturnValue)
                        csvWriter.Write(vbTab)
                        csvWriter.Write("{0}", defMethods(i).Name)
                        csvWriter.Write(vbTab)

                        p.Clear()

                        For j As Integer = 0 To defMethods(i).ParameterName.Length - 1
                            If j > 0 Then
                                p.Append(", ")
                            End If

                            p.Append(defMethods(i).ParameterType(j))
                            p.Append(" ")
                            p.Append(defMethods(i).ParameterName(j))
                        Next

                        csvWriter.Write("{0}", p.ToString())
                        csvWriter.WriteLine("")
                    Next

                    csvWriter.Close()

            End Select

        End Sub

#End Region

#Region "個別で使用するメソッド"

        Public Sub ShowAssembly()

            '現在のアプリケーションドメインに読み込まれている
            'すべてのアセンブリの完全限定名を表示する
            Dim asms As [Assembly]() = AppDomain.CurrentDomain.GetAssemblies()
            Dim a As [Assembly]

            Console.WriteLine("アセンブリ名出力開始")
            For Each a In asms
                Console.WriteLine(a.FullName)
            Next a
            Console.WriteLine("アセンブリ名出力終了")

        End Sub

        Public Sub DefMethodsClear(ByRef m As DefMethod)

            m.ObjectName = ""
            m.Accessibility = ""
            m.Accessibility2 = ""
            m.ReturnValue = ""
            m.Name = ""

        End Sub

#End Region

    End Class

End Namespace
