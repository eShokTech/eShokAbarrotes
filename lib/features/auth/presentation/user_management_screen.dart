import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../data/user_repository.dart';
import '../domain/auth_policy.dart';
import '../providers/auth_providers.dart';
class UserManagementScreen extends ConsumerStatefulWidget{
 const UserManagementScreen({super.key});
 @override ConsumerState<UserManagementScreen> createState()=>_UserManagementScreenState();
}
class _UserManagementScreenState extends ConsumerState<UserManagementScreen>{
 Future<void> addUser() async{
  final name=TextEditingController(),username=TextEditingController(),password=TextEditingController(),pin=TextEditingController();
  var role=UserRole.cashier; final key=GlobalKey<FormState>();
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
   title:const Text('Nuevo usuario'),
   content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    TextFormField(controller:name,decoration:const InputDecoration(labelText:'Nombre'),validator:(v)=>v==null||v.trim().isEmpty?'Campo obligatorio':null),
    TextFormField(controller:username,decoration:const InputDecoration(labelText:'Usuario'),validator:(v)=>v==null||!isValidUsername(v)?'Usuario inválido':null),
    TextFormField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Contraseña (10 caracteres mínimo)'),validator:(v)=>v==null||!isValidPassword(v)?'Contraseña demasiado corta':null),
    TextFormField(controller:pin,obscureText:true,keyboardType:TextInputType.number,maxLength:6,decoration:const InputDecoration(labelText:'PIN (6 números)'),validator:(v)=>v==null||!isValidPin(v)?'PIN inválido':null),
    DropdownButtonFormField<UserRole>(initialValue:role,decoration:const InputDecoration(labelText:'Rol'),items:UserRole.values.where((r)=>r!=UserRole.owner).map((r)=>DropdownMenuItem(value:r,child:Text(r.label))).toList(),onChanged:(v)=>setDialog(()=>role=v??role)),
   ]))),
   actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Crear'))],
  )));
  if(ok==true&&mounted){
   try{
    await ref.read(userRepositoryProvider).createUser(displayName:name.text,username:username.text,password:password.text,pin:pin.text,role:role,actorUserId:ref.read(authSessionProvider).userId);
    setState((){}); if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Usuario creado.')));
   }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is UserValidationException?e.message:'No se pudo crear el usuario.')));}
  }
  name.dispose();username.dispose();password.dispose();pin.dispose();
 }
 Future<void> toggleBiometric() async {
  final id = ref.read(authSessionProvider).userId;
  if (id == null) return;
  try {
   final repo = ref.read(userRepositoryProvider);
   final user = await repo.findById(id);
   if (user == null) return;
   if (user.biometricEnabled) {
    await repo.setBiometricEnabled(id, false);
   } else {
    final auth = LocalAuthentication();
    if (!await auth.canCheckBiometrics || !await auth.isDeviceSupported()) {
     throw const UserValidationException('Este dispositivo no tiene biometría disponible.');
    }
    final accepted = await auth.authenticate(
     localizedReason: 'Confirma tu identidad para activar el acceso biométrico',
     options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
    );
    if (accepted) await repo.setBiometricEnabled(id, true);
   }
   if (mounted) setState(() {});
  } catch (e) {
   if (mounted) ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(e is UserValidationException ? e.message : 'No se pudo cambiar la biometría.')),
   );
  }
 }
 Future<void> toggle(AppUser user)async{
  try{await ref.read(userRepositoryProvider).setActive(user.id,!user.isActive,actorUserId:ref.read(authSessionProvider).userId);setState((){});}
  catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is UserValidationException?e.message:'No se pudo actualizar el usuario.')));}
 }
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:const Text('Usuarios y permisos'),actions:[IconButton(tooltip:'Activar o desactivar biometría de mi cuenta',onPressed:toggleBiometric,icon:const Icon(Icons.fingerprint))]),
  floatingActionButton:FloatingActionButton.extended(onPressed:addUser,icon:const Icon(Icons.person_add_alt_1),label:const Text('Nuevo usuario')),
  body:FutureBuilder<List<AppUser>>(future:ref.read(userRepositoryProvider).listUsers(),builder:(context,snapshot){
   if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
   if(snapshot.data!.isEmpty)return const Center(child:Text('Todavía no hay usuarios.'));
   return ListView.separated(padding:const EdgeInsets.all(16),itemCount:snapshot.data!.length,separatorBuilder:(_,_)=>const Divider(height:1),itemBuilder:(context,index){
    final user=snapshot.data![index],role=UserRole.fromStorage(user.role);
    return ListTile(leading:CircleAvatar(child:Text(user.displayName.characters.first.toUpperCase())),title:Text(user.displayName),subtitle:Text('@'+user.username+' · '+role.label),trailing:user.role==UserRole.owner.name?const Chip(label:Text('Propietario')):Switch(value:user.isActive,onChanged:(_)=>toggle(user)));
   });
  }),
 );
}
