Imports System
Imports System.Runtime.InteropServices
Imports System.Text
Imports System.Threading
Imports Microsoft.VisualBasic.Constants
Imports Microsoft.VisualBasic.Conversion
'Imports System.Management
'Imports System.Runtime.InteropServices

Namespace SystemUtil

    Public Class IPConfigConst
        Public Const MAX_ADAPTER_NAME As Integer = 128
        Public Const MAX_HOSTNAME_LEN As Integer = 128
        Public Const MAX_DOMAIN_NAME_LEN As Integer = 128
        Public Const MAX_SCOPE_ID_LEN As Integer = 256
        Public Const MAX_ADAPTER_DESCRIPTION_LENGTH As Integer = 128
        Public Const MAX_ADAPTER_NAME_LENGTH As Integer = 256
        Public Const MAX_ADAPTER_ADDRESS_LENGTH As Integer = 8
        Public Const DEFAULT_MINIMUM_ENTITIES As Integer = 32
        Public Const ERROR_BUFFER_OVERFLOW As Integer = 111
        Public Const ERROR_SUCCESS As Integer = 0
        Public Const ERROR_INVALID_PARAMETER As Integer = 87
        Public Const ERROR_NO_DATA As Integer = 232
        Public Const ERROR_NOT_SUPPORTED As Integer = 50
    End Class

    Public Class IPAdapterTypes
        Public Const MIB_IF_TYPE_OTHER As Integer = 1
        Public Const MIB_IF_TYPE_ETHERNET As Integer = 6
        Public Const MIB_IF_TYPE_TOKENRING As Integer = 9
        Public Const MIB_IF_TYPE_FDDI As Integer = 15
        Public Const MIB_IF_TYPE_PPP As Integer = 23
        Public Const MIB_IF_TYPE_LOOPBACK As Integer = 24
        Public Const MIB_IF_TYPE_SLIP As Integer = 28
    End Class


    <StructLayout(LayoutKind.Sequential, CharSet:=CharSet.Ansi)> Public Structure IPAdapterInfo
        Public NextPointer As IntPtr
        Public ComboIndex As Integer
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=IPConfigConst.MAX_ADAPTER_NAME_LENGTH + 4)> Public AdapterName As String
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=IPConfigConst.MAX_ADAPTER_DESCRIPTION_LENGTH + 4)> Public Description As String
        Public AddressLength As Integer
        <MarshalAs(UnmanagedType.ByValArray, SizeConst:=IPConfigConst.MAX_ADAPTER_ADDRESS_LENGTH)> Public Address() As Byte
        Public Index As Integer
        Public Type As Integer
        Public DhcpEnabled As Integer
        Public CurrentIPAddress As IntPtr
        Public IPAddressList As IPAddrString
        Public GatewayList As IPAddrString
        Public DhcpServer As IPAddrString
        Public HaveWins As Boolean
        Public PrimaryWinsServer As IPAddrString
        Public SecondaryWinsServer As IPAddrString
        Public LeaseObtained As Integer
        Public LeaseExpires As Integer
    End Structure


    <StructLayout(LayoutKind.Sequential, CharSet:=CharSet.Ansi)> Public Structure IPAddrString
        Public NextPointer As IntPtr
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=4 * 4)> Public IPAddressString As String
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=4 * 4)> Public IPMaskString As String
        Public Context As Integer
    End Structure

    <StructLayout(LayoutKind.Sequential, CharSet:=CharSet.Auto)> Public Structure IPAdapterIndexMap
        Public Index As Integer
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=IPConfigConst.MAX_ADAPTER_NAME)> Public Name As String
    End Structure

    <StructLayout(LayoutKind.Sequential, CharSet:=CharSet.Auto)> Public Structure IPInterfaceInfo
        Public NumAdapters As Integer
        Public Adapter As IPAdapterIndexMap
    End Structure

    <StructLayout(LayoutKind.Sequential, CharSet:=CharSet.Ansi)> Public Class FixedInfo
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=IPConfigConst.MAX_HOSTNAME_LEN + 4)> Public HostName As String
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=IPConfigConst.MAX_DOMAIN_NAME_LEN + 4)> Public DomainName As String
        Public CurrentServerList As IntPtr
        Public DnsServerList As IPAddrString
        Public NodeType As Integer
        <MarshalAs(UnmanagedType.ByValTStr, SizeConst:=IPConfigConst.MAX_SCOPE_ID_LEN + 4)> Public ScopeId As String
        Public EnableRouting As Integer
        Public EnableProxy As Integer
        Public EnableDns As Integer
    End Class

    Public Class LibWrap
        Declare Auto Function GetNetworkParams Lib "Iphlpapi.dll" (ByVal PFixedInfoBuffer As Byte(), ByRef size As Integer) As Integer
        Declare Auto Function GetAdaptersInfo Lib "Iphlpapi.dll" (ByVal PAdapterInfoBuffer As Byte(), ByRef size As Integer) As Integer
        Declare Auto Function GetInterfaceInfo Lib "Iphlpapi.dll" (ByVal PIfTableBuffer As Byte(), ByRef size As Integer) As Integer
        Declare Auto Sub CopyMemoryFixedInfo Lib "Kernel32.dll" Alias "CopyMemory" (<Out()> ByVal dest As FixedInfo, ByVal source As Byte(), ByVal size As Integer)
        Declare Auto Sub CopyMemoryIPAddrString Lib "Kernel32.dll" Alias "CopyMemory" (ByRef dest As IPAddrString, ByVal source As IntPtr, ByVal size As Integer)
        Declare Auto Sub CopyMemoryIPAdapterInfo Lib "Kernel32.dll" Alias "CopyMemory" (ByRef dest As IPAdapterInfo, ByVal source As Byte(), ByVal size As Integer)
        Declare Auto Sub CopyMemoryIPAdapterInfoP Lib "Kernel32.dll" Alias "CopyMemory" (ByRef dest As IPAdapterInfo, ByVal source As IntPtr, ByVal size As Integer)
        Declare Auto Sub CopyMemoryInt Lib "Kernel32.dll" Alias "CopyMemory" (ByRef dest As Integer, ByRef source As Byte, ByVal size As Integer)
        Declare Auto Sub CopyMemoryIPAdapterIndexMap Lib "Kernel32.dll" Alias "CopyMemory" (ByRef dest As IPAdapterIndexMap, ByRef source As Byte, ByVal size As Integer)
        Declare Auto Function IpReleaseAddress Lib "Iphlpapi.dll" (ByRef AdapterInfo As IPAdapterIndexMap) As Integer
        Declare Auto Function IpRenewAddress Lib "Iphlpapi.dll" (ByRef AdapterInfo As IPAdapterIndexMap) As Integer
    End Class

    Public Class NetworkUtil
        Public Shared Sub usage()
            Console.WriteLine("Usage: Iprenew [ -l ] [ -r<index id> ] [-n<index id>]")
            Console.WriteLine(vbTab & "-l List adapters with corresponding index ID and other information")
            Console.WriteLine(vbTab & "-r Release IP address for adapter index             ID")
            Console.WriteLine(vbTab & "-n Renew IP address for adapter index             ID")
        End Sub

        Public Function chkIpAdpt() As Integer

            Dim retValue As Integer
            Dim size As Integer
            Dim optList As Boolean = False
            Dim optRelease As Boolean = False
            Dim optRenew As Boolean = False
            Dim temp As String = String.Empty
            Dim ifEthernet As Boolean = False
            Dim index As Integer = 0
            Dim i As Integer

            'If args.Length = 0 Then
            '    usage()
            '    Return
            'End If

            'checking for command line arguments    
            'For i = 0 To args.Length - 1
            '    If ((args(i).Chars(0) = "-") Or (args(i).Chars(0) = "/")) Then

            '        Select Case args(i).Chars(1)
            '            Case "l"
            '                'to list all adapter information
            '                optList = True

            '            Case "r"
            '                'to release IP address for given index
            '                optRelease = True
            '                If (args(i).Length >= 2) Then
            '                    temp = args(i).Substring(2, args(i).Length - 2)
            '                    index = Int32.Parse(temp)
            '                Else
            '                    usage()
            '                End If

            '            Case "n"
            '                'to renew IP address for given index
            '                optRenew = True
            '                If (args(i).Length >= 2) Then
            '                    temp = args(i).Substring(2, args(i).Length - 2)
            '                    index = Int32.Parse(temp)
            '                Else
            '                    usage()
            '                End If

            '            Case Else
            '                usage()
            '                Return
            '        End Select

            '    End If
            'Next i
            optList = True
            If (optRelease Or optRenew) Then
                Console.WriteLine("Given Adapter Index : " & index)
            End If

            'print all the network adapter information
            If (optList) Then

                'since Byte[] is class, we can pass Nothing as parameter
                'to get the required buffer size
                retValue = LibWrap.GetNetworkParams(Nothing, size)

                'checking for error
                If (retValue <> IPConfigConst.ERROR_SUCCESS And retValue <> IPConfigConst.ERROR_BUFFER_OVERFLOW) Then
                    Console.WriteLine("Error invoking GetNetworkParams() : " + retValue.ToString())
                    Return -1
                End If

                'creating a buffer with required size
                Dim PFixedInfoBuffer(size) As Byte

                'Invoking GetNetworkParams()
                retValue = LibWrap.GetNetworkParams(PFixedInfoBuffer, size)

                If (retValue <> IPConfigConst.ERROR_SUCCESS) Then
                    Console.WriteLine("Error invoking GetNetworkParams() " + retValue.ToString())
                    Return -1
                End If

                Dim PFixedInfo As New FixedInfo

                'copy from the Buffer to the FIXED_INFO structure
                LibWrap.CopyMemoryFixedInfo(PFixedInfo, PFixedInfoBuffer, _
                Marshal.SizeOf(PFixedInfo))

                Console.WriteLine("Windows IP Configuration:")
                Console.WriteLine("")
                Console.WriteLine(vbTab & vbTab & "HostName....................: " & PFixedInfo.HostName)
                Console.WriteLine(vbTab & vbTab & "DomainName..................: " + PFixedInfo.DomainName)

                Dim List As New IPAddrString
                Dim ListNext As New IntPtr

                'Linked list of IP_ADDR_STRING structures that
                'specify the set of DNS servers used by the local computer.
                Console.Write(vbTab & vbTab & "DnsServerList............... : ")
                Console.WriteLine(PFixedInfo.DnsServerList.IPAddressString)
                ListNext = PFixedInfo.DnsServerList.NextPointer
                While (ListNext.ToInt32() <> 0)
                    LibWrap.CopyMemoryIPAddrString(List, ListNext, Marshal.SizeOf(List))
                    Console.WriteLine(vbTab & vbTab & vbTab & vbTab & vbTab & vbTab & List.IPAddressString)
                    ListNext = List.NextPointer
                End While
                Select Case (PFixedInfo.NodeType)

                    Case 1
                        Console.WriteLine(vbTab & vbTab & "NodeType................... : Broadcast")
                    Case 2
                        Console.WriteLine(vbTab & vbTab & "NodeType................... : Peer to Peer")
                    Case 4
                        Console.WriteLine(vbTab & vbTab & "NodeType................... : Mixed")
                    Case 8
                        Console.WriteLine(vbTab & vbTab & "NodeType................... : Hybrid")
                    Case Else
                        Console.WriteLine(vbTab & vbTab & "NodeType................... : Unknown")
                End Select

                If (PFixedInfo.EnableRouting <> 0) Then
                    Console.WriteLine(vbTab & vbTab & "IP RoutingEnabled.......... : Yes")
                Else
                    Console.WriteLine(vbTab & vbTab & "IP Routingenabled.......... : No")
                End If

                If (PFixedInfo.EnableProxy <> 0) Then
                    Console.WriteLine(vbTab & vbTab & "WINS ProxyEnabled.......... : Yes")
                Else
                    Console.WriteLine(vbTab & vbTab & "WINS Proxy notenabled...... : No")
                End If

                If (PFixedInfo.EnableDns <> 0) Then
                    Console.WriteLine(vbTab & vbTab & "NetBIOS Resolution UsesDNS:            Yes")
                Else
                    Console.WriteLine(vbTab & vbTab & "NetBIOS Resolution UsesDNS:            No")
                End If
                Console.WriteLine()
                Console.WriteLine()

                're-intializing the size
                size = 0

                'since Byte[] is class, we can pass null as parameter
                'to get the required buffer size
                retValue = LibWrap.GetAdaptersInfo(Nothing, size)
                'retValue = LibWrap.GetAdaptersInfo(IPAdapterInfoBuffer, size)

                'checking for error
                If (retValue = IPConfigConst.ERROR_NO_DATA) Then
                    Return 0
                End If
                If (retValue <> IPConfigConst.ERROR_SUCCESS And retValue <> IPConfigConst.ERROR_BUFFER_OVERFLOW) Then
                    Console.WriteLine("Error invoking GetAdaptersInfo() : " & retValue.ToString)
                    Return -1
                End If

                Dim IPAdapterInfoBuffer(size) As Byte
                Dim PAdapterInfo As New IPAdapterInfo

                'Invoking GetAdapterInfo()
                retValue = LibWrap.GetAdaptersInfo(IPAdapterInfoBuffer, size)

                'checking for error
                If (retValue <> IPConfigConst.ERROR_SUCCESS) Then
                    Console.WriteLine("Error invoking GetAdaptersInfo() : " + retValue.ToString())
                    Return -1
                End If

                'copy from the Buffer to the IP_ADAPTER_INFO structure
                LibWrap.CopyMemoryIPAdapterInfo(PAdapterInfo, IPAdapterInfoBuffer, Marshal.SizeOf(PAdapterInfo))

                'pointing next block for IP_ADAPTER_INFO
                Dim AdapterInfoNext As New IntPtr

                Do
                    Select Case PAdapterInfo.Type
                        Case IPAdapterTypes.MIB_IF_TYPE_ETHERNET
                            Console.Write("Ethernet adapter ")
                            ifEthernet = True

                        Case IPAdapterTypes.MIB_IF_TYPE_TOKENRING
                            Console.Write("Token Ring adapter ")

                        Case IPAdapterTypes.MIB_IF_TYPE_FDDI
                            Console.Write("FDDI adapter ")

                        Case IPAdapterTypes.MIB_IF_TYPE_PPP
                            Console.Write("PPP adapter ")

                        Case IPAdapterTypes.MIB_IF_TYPE_LOOPBACK
                            Console.Write("Loopback adapter ")

                        Case IPAdapterTypes.MIB_IF_TYPE_SLIP
                            Console.Write("Slip adapter ")

                        Case IPAdapterTypes.MIB_IF_TYPE_OTHER
                            Console.Write("Other type of adapter")

                        Case Else
                            Console.Write("Other adapter ")
                    End Select
                    Console.WriteLine(PAdapterInfo.AdapterName & vbCr)
                    Console.WriteLine(vbTab & vbTab & "AdapterIndex............... : " + PAdapterInfo.Index.ToString())
                    Console.WriteLine(vbTab & vbTab & "Description................. : " + PAdapterInfo.Description)
                    Console.Write(vbTab & vbTab & "Physical Address............: ")
                    Dim l As Integer
                    For l = 0 To PAdapterInfo.AddressLength - 1
                        If (l = PAdapterInfo.AddressLength - 1) Then
                            Console.WriteLine(Hex(PAdapterInfo.Address(l)))
                        Else
                            Console.Write(Hex(PAdapterInfo.Address(l)) + "-")
                        End If
                    Next l

                    If (PAdapterInfo.DhcpEnabled <> 0) Then
                        Console.WriteLine(vbTab & vbTab & "DHCPEnabled................ : Yes")
                    Else
                        Console.WriteLine(vbTab & vbTab & "DHCPEnabled................ : No")
                    End If

                    'IP Address list
                    Console.WriteLine(vbTab & vbTab & "IPAddress.................. : " + PAdapterInfo.IPAddressList.IPAddressString)
                    Console.WriteLine(vbTab & vbTab & "SubnetMask................. : " + PAdapterInfo.IPAddressList.IPMaskString)

                    ' IP Address と SubnetMask が "0:0:0:0" であればケーブル未接続とする
                    If PAdapterInfo.IPAddressList.IPAddressString = "0.0.0.0" And _
                        PAdapterInfo.IPAddressList.IPMaskString = "0.0.0.0" Then
                        Return 0
                    End If

                    Dim PIPList As New IntPtr
                    PIPList = PAdapterInfo.IPAddressList.NextPointer
                    Dim IPAddressList As New IPAddrString
                    While (PIPList.ToInt32() <> 0)
                        LibWrap.CopyMemoryIPAddrString(IPAddressList, PIPList, Marshal.SizeOf(IPAddressList))
                        Console.WriteLine(vbTab & vbTab & "IPAddress.................. : " + IPAddressList.IPAddressString)
                        Console.WriteLine(vbTab & vbTab & "SubnetMask................. : " + IPAddressList.IPMaskString)
                        PIPList = IPAddressList.NextPointer
                    End While

                    'Gateway List                    
                    Console.WriteLine(vbTab & vbTab & " DefaultGateway............. : " + PAdapterInfo.GatewayList.IPAddressString)
                    Dim PGateway As New IntPtr
                    PGateway = PAdapterInfo.GatewayList.NextPointer
                    Dim IPGatewayList As New IPAddrString
                    While (PGateway.ToInt32 <> 0)
                        LibWrap.CopyMemoryIPAddrString(IPGatewayList, PGateway, Marshal.SizeOf(IPGatewayList))
                        Console.WriteLine(vbTab & vbTab & "GatewayAddress............. : " + IPGatewayList.IPAddressString)
                        PGateway = IPGatewayList.NextPointer
                    End While

                    Console.WriteLine(vbTab & vbTab & "DHCPServer................. : " + PAdapterInfo.DhcpServer.IPAddressString)
                    Console.WriteLine(vbTab & vbTab & "Primary WINSServer......... : " + PAdapterInfo.PrimaryWinsServer.IPAddressString)
                    Console.WriteLine(vbTab & vbTab & "GatewayAddress............. : " + PAdapterInfo.SecondaryWinsServer.IPAddressString)

                    'date and time when Lease is obtained and expired
                    If (ifEthernet) Then

                        Dim LeaseObt As Date = New DateTime(1970, 1, 1)
                        Dim LeaseExp As Date = New DateTime(1970, 1, 1)
                        LeaseObt = LeaseObt.AddSeconds(PAdapterInfo.LeaseObtained)
                        LeaseExp = LeaseExp.AddSeconds(PAdapterInfo.LeaseExpires)

                        Console.WriteLine(vbTab & vbTab & "LeaseObtained.............. : " + LeaseObt.ToString())
                        Console.WriteLine(vbTab & vbTab & "LeaseExpires............... : " + LeaseExp.ToString())
                    End If

                    'setting it to next Adapter information
                    AdapterInfoNext = PAdapterInfo.NextPointer

                    If (AdapterInfoNext.ToInt32 <> 0) Then
                        LibWrap.CopyMemoryIPAdapterInfoP(PAdapterInfo, AdapterInfoNext, Marshal.SizeOf(PAdapterInfo))
                    End If
                    Console.WriteLine()
                    Console.WriteLine()

                Loop While (AdapterInfoNext.ToInt32 <> 0)
                'Depending on the number of adapters
            End If

            'Re-initializing the size
            size = 0

            'if IP Release or Renew
            If (optRelease Or optRenew) Then

                'since Byte[] is class, we can pass null as parameter
                'to get the required buffer size
                LibWrap.GetInterfaceInfo(Nothing, size)

                'Checking for error
                If (retValue <> IPConfigConst.ERROR_SUCCESS And _
                retValue <> IPConfigConst.ERROR_BUFFER_OVERFLOW) Then
                    Console.WriteLine("Error invoking GetInterfaceInfo() : " & retValue.ToString)
                    Return -1
                End If

                Dim PIfTableBuffer(size) As Byte
                Dim PIfTable As New IPInterfaceInfo

                'invoking GetInterfaceInfo()
                retValue = LibWrap.GetInterfaceInfo(PIfTableBuffer, size)

                'checking for error
                If (retValue <> IPConfigConst.ERROR_SUCCESS) Then
                    Console.WriteLine("Error Value from GetInterfaceInfo(): " & retValue.ToString)
                    Return -1
                End If

                Dim NumAdapters As Integer = 0
                Dim byteCount As Integer = 0

                'copy from PIfTableBuffer to NumAdapters
                LibWrap.CopyMemoryInt(NumAdapters, PIfTableBuffer(byteCount), 4)

                byteCount = byteCount + 4

                If (NumAdapters = 0) Then
                    Console.WriteLine("No Adpaters found")
                    Return -1
                End If

                Dim PIPAdapterIndexMap As New IPAdapterIndexMap

                For i = 0 To NumAdapters - 1
                    'copy from PIfTableBuffer to IP_ADAPTER_INDEX_MAP Structure
                    LibWrap.CopyMemoryIPAdapterIndexMap(PIPAdapterIndexMap, PIfTableBuffer(byteCount), Marshal.SizeOf(PIPAdapterIndexMap))
                    byteCount = byteCount + Marshal.SizeOf(PIPAdapterIndexMap)

                    'checking for index number
                    If (index = PIPAdapterIndexMap.Index) Then

                        'if IP Release
                        If (optRelease) Then

                            retValue = LibWrap.IpReleaseAddress(PIPAdapterIndexMap)
                            If (retValue <> IPConfigConst.ERROR_SUCCESS) Then
                                Console.WriteLine("Error invoking IPRelease: " & retValue)
                                Return -1
                            End If

                            Console.WriteLine("IP Address Released....")
                        End If

                        'if IP Renew
                        If (optRenew) Then
                            retValue = LibWrap.IpRenewAddress(PIPAdapterIndexMap)
                            If (retValue <> IPConfigConst.ERROR_SUCCESS) Then
                                Console.WriteLine("Error invoking IPRenew: " & retValue)
                                Return -1
                            End If

                            Console.WriteLine("IP Address Renewed....")
                        End If
                    End If

                Next i
            End If
            Return 1
        End Function
    End Class
    '    'Declare Auto Function MBox Lib "user32.dll" _
    '    'Alias "MessageBox" (ByVal hWnd As Integer, _
    '    '   ByVal txt As String, ByVal caption As String, _
    '    '   ByVal Typ As Integer) As Integer
    '    '<DllImport("iphlpapi.dll", EntryPoint:="GetAdaptersInfo", CharSet:=CharSet.Ansi)> _
    '    Declare Auto Function GetAdaptersInfo Lib "iphlpapi.dll" _
    '    Alias "GetAdaptersInfo" (ByVal pAdapterInfo As IntPtr, ByRef pBufOutLen As UInt64) As Int32



    '    Public Sub GetAdapters()
    '        Dim structSize As Int32 = Marshal.SizeOf(GetType(IP_ADAPTER_INFO))
    '        Dim pArray As IntPtr = Marshal.AllocHGlobal(structSize)


    '        Dim len As UInt64 = Convert.ToUInt64(structSize)
    '        Dim ret As Int32 = GetAdaptersInfo(pArray, len)


    '        If ret = 111 Then
    '            ' Buffer was too small, reallocate the correct size for the buffer.
    '            pArray = Marshal.ReAllocHGlobal(pArray, New IntPtr(Convert.ToInt64(len)))
    '            ret = GetAdaptersInfo(pArray, len)
    '        End If


    '        If ret = 0 Then
    '            ' Call succeeded
    '            Dim pEntry As IntPtr = pArray
    '            Do
    '                ' Retrieve the adapter info from the memory address.
    '                Dim Entry As IP_ADAPTER_INFO = CType(Marshal.PtrToStructure(pEntry, GetType(IP_ADAPTER_INFO)), IP_ADAPTER_INFO)
    '                pEntry = Entry.Next
    '            Loop Until IntPtr.op_Equality(pEntry, IntPtr.Zero)
    '        End If


    '        Marshal.FreeHGlobal(pArray)
    '    End Sub



    '    Public Const NO_ERROR = 0
    '    Public Const ERROR_BUFFER_OVERFLOW = 111
    '    Public Const ERROR_INVALID_PARAMETER = 87
    '    Public Const ERROR_NO_DATA = 232
    '    Public Const ERROR_NOT_SUPPORTED = 50

    '    Public Const MAX_ADAPTER_DESCRIPTION_LENGTH = 128  '// arb.
    '    Public Const MAX_ADAPTER_NAME_LENGTH = 256         '// arb.
    '    Public Const MAX_ADAPTER_ADDRESS_LENGTH = 8

    '    Public Class IP_ADDRESS_STRING
    '        Public Addr(15) As Byte
    '    End Class

    '    Public Class IP_ADDR_STRING
    '        Public pNext As Long
    '        Public IpAddress As IP_ADDRESS_STRING
    '        Public IpMask As IP_ADDRESS_STRING
    '        Public Context As Long
    '    End Class

    '    Public Class __IP_ADAPTER_INFO
    '        Public pNext As Long
    '        Public ComboIndex As Long
    '        Public AdapterName() As Byte 'MAX_ADAPTER_NAME_LENGTH + 3) As Byte
    '        Public Description() As Byte 'MAX_ADAPTER_DESCRIPTION_LENGTH + 3) As Byte
    '        Public AddressLength As Long
    '        Public Address() As Byte 'MAX_ADAPTER_ADDRESS_LENGTH - 1) As Byte
    '        Public dwIndex As Long
    '        Public uType As Long
    '        Public bDhcpEnabled As Long
    '        Public pCurrentIpAddress As Long
    '        Public IpAddressList As IP_ADDR_STRING
    '        Public GatewayList As IP_ADDR_STRING
    '        Public DhcpServer As IP_ADDR_STRING
    '        Public bHaveWins As Long
    '        Public PrimaryWinsServer As IP_ADDR_STRING
    '        Public SecondaryWinsServer As IP_ADDR_STRING
    '        Public LeaseObtained As Long           'time_t
    '        Public LeaseExpires As Long            'time_t
    '    End Class

    '    Public Declare Function GetAdaptersInfo Lib "IPHLPAPI.DLL" ( _
    '    ByVal pAdapterInfo As Byte, _
    '    ByVal pOutBufLen As Long) As Long

    '    Public Declare Sub CopyMemory Lib "kernel32" Alias "RtlMoveMemory" ( _
    '    ByVal Destination As Object, _
    '    ByVal Source As Object, _
    '        ByVal Length As Long)



    '    Private udtIPAdaptInfo() As IP_ADAPTER_INFO

    '    Private Sub ss()

    '        '' アダプタアドレス
    '        'lblMACAddr.Caption = ByteToMACAddr(udtIPAdaptInfo(Combo1.ListIndex).Address, udtIPAdaptInfo(Combo1.ListIndex).AddressLength)
    '        '' IPアドレス
    '        'lblIPAddr.Caption = ByteToStr(udtIPAdaptInfo(Combo1.ListIndex).IpAddressList.IpAddress.Addr)
    '        '' サブネットマスク
    '        'lblSubnet.Caption = ByteToStr(udtIPAdaptInfo(Combo1.ListIndex).IpAddressList.IpMask.Addr)
    '        '' ゲートウェイ
    '        'lblGateway.Caption = ByteToStr(udtIPAdaptInfo(Combo1.ListIndex).GatewayList.IpAddress.Addr)
    '        '' DHCP
    '        'lblDHCP.Caption = ByteToStr(udtIPAdaptInfo(Combo1.ListIndex).DhcpServer.IpAddress.Addr)
    '        '' プライマリWINS
    '        'lblWINS1.Caption = ByteToStr(udtIPAdaptInfo(Combo1.ListIndex).PrimaryWinsServer.IpAddress.Addr)
    '        '' セカンダリWINS
    '        'lblWINS2.Caption = ByteToStr(udtIPAdaptInfo(Combo1.ListIndex).SecondaryWinsServer.IpAddress.Addr)

    '        'If udtIPAdaptInfo(0).bDhcpEnabled = 0 Or _
    '        '   lblIPAddr.Caption = "0.0.0.0" Then
    '        '    lblLeaseObtain.Caption = ""
    '        '    lblLeaseExpire.Caption = ""
    '        'Else
    '        '    ' DHCPリース取得日
    '        '    lblLeaseObtain.Caption = Format$(DateAdd("s", udtIPAdaptInfo(Combo1.ListIndex).LeaseObtained, #1/1/1970#), "yyyy/mm/dd hh:nn:ss")
    '        '    ' DHCPリース期限
    '        '    lblLeaseExpire.Caption = Format$(DateAdd("s", udtIPAdaptInfo(Combo1.ListIndex).LeaseExpires, #1/1/1970#), "yyyy/mm/dd hh:nn:ss")
    '        'End If

    '    End Sub

    '    Public Sub tst()

    '        Dim bytAdaptInfo() As Byte
    '        Dim lngBufLen As Long
    '        Dim lngRet As Long
    '        Dim lngPtr As Long
    '        Dim i As Integer

    '        ' データの取得バッファの初期化
    '        ReDim udtIPAdaptInfo(0)
    '        ReDim bytAdaptInfo(0)

    '        ' アダプタ情報を取得するために必要なバッファサイズを取得する
    '        lngRet = GetAdaptersInfo(bytAdaptInfo(0), lngBufLen)

    '        'Select Case lngRet

    '        '    Case ERROR_BUFFER_OVERFLOW  ' バッファサイズが小さい

    '        '        ' 取得したバッファサイズより必要なバッファを確保
    '        '        ReDim bytAdaptInfo(lngBufLen)

    '        '        ' アダプタ情報を取得する
    '        '        lngRet = GetAdaptersInfo(bytAdaptInfo(0), lngBufLen)

    '        '        If lngRet = NO_ERROR Then

    '        '            ' 取得したアダプタ情報をユーザー定義型変数へコピー
    '        '            Dim a(12) As Byte

    '        '            Dim ii As Integer
    '        '            System.Object()
    '        '            Array.GetLength(udtIPAdaptInfo(0))
    '        '            a = CType(udtIPAdaptInfo(0), Byte())
    '        '            ii = a.Length

    '        '            CopyMemory(udtIPAdaptInfo(0), bytAdaptInfo(0), udtIPAdaptInfo(0))
    '        '            lngPtr = udtIPAdaptInfo(0).pNext
    '        '            i = 0
    '        '            Do While Not lngPtr = 0 ' 配列の次のアドレスへのポインタをチェックする
    '        '                i = i + 1
    '        '                ReDim Preserve udtIPAdaptInfo(i)
    '        '                CopyMemory(udtIPAdaptInfo(i), lngPtr, LenB(udtIPAdaptInfo(0)))
    '        '                lngPtr = udtIPAdaptInfo(i).pNext
    '        '            Loop

    '        '            ' ComboBoxへアダプタの種類をセットする
    '        '            For i = 0 To UBound(udtIPAdaptInfo)
    '        '                Combo1.AddItem(ByteToStr(udtIPAdaptInfo(i).Description))
    '        '            Next
    '        '            Combo1.ListIndex = 0

    '        '        End If

    '        '        ' エラー表示
    '        '    Case ERROR_INVALID_PARAMETER
    '        '        MsgBox("出力バッファへのアクセスが許可されていないか、パラメータが不正です", vbCritical)

    '        '    Case ERROR_NO_DATA
    '        '        MsgBox("このコンピュータにはアダプタ情報が存在しません", vbCritical)

    '        '    Case ERROR_NOT_SUPPORTED
    '        '        MsgBox("このバージョンのOSでこの機能はサポートされていません", vbCritical)

    '        'End Select

    '    End Sub

    '    ' バイト配列よりアダプタのアドレスを文字列型に生成する
    '    Private Function ByteToMACAddr(ByVal bytDest As Object, ByVal BufLen As Long) As String
    '        Dim strBuf As String = String.Empty
    '        Dim i As Integer
    '        On Error Resume Next
    '        For i = 0 To BufLen - 1
    '            If i > 0 Then strBuf = strBuf & "-"
    '            strBuf = strBuf & Right$("00" & Hex$(bytDest(i)), 2)
    '        Next
    '        ByteToMACAddr = strBuf
    '    End Function

    '    ' バイト配列よりNULL終端までのデータで文字列型を生成
    '    'Private Function ByteToStr(ByVal bytDest As Object) As String
    '    '    Dim strBuf As String = String.Empty
    '    '    strBuf = StrConv(bytDest, vbUnicode)
    '    '    ByteToStr = Left$(strBuf, InStr(1, strBuf, vbNullChar) - 1)
    '    'End Function

    '    'Public Function tst()
    '    '    Dim scope As New ManagementScope("root\default")
    '    '    scope.Connect()
    '    '    Dim newClass As New ManagementClass(scope, _
    '    '        New ManagementPath, _
    '    '        Nothing)
    '    '    Return 0

    '    'End Function

    'End Class

End Namespace
