import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

class AdminNotificationsScreen extends StatelessWidget {
  const AdminNotificationsScreen({super.key});
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[const Text('Notifications',style:TextStyle(fontSize:24,fontWeight:FontWeight.w800,color:AppColors.ink)),const SizedBox(height:6),const Text('La diffusion des notifications push sera activée après le raccordement FCM/APNs.',style:TextStyle(color:AppColors.muted)),const SizedBox(height:16),I24HCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Nouvelle notification',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),const SizedBox(height:12),const TextField(decoration:InputDecoration(labelText:'Titre')),const SizedBox(height:10),const TextField(maxLines:3,decoration:InputDecoration(labelText:'Message')),const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:null,icon:const Icon(Icons.send_outlined),label:const Text('Service push à configurer')))])),const SizedBox(height:18),const SectionTitle(title:'Historique'),const I24HCard(child:Text('Aucune notification réelle enregistrée pour le moment.'))]);
}
