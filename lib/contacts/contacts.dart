import "package:flutter/material.dart";
import "package:provider/provider.dart";
import "contacts_dbworker.dart";
import "contacts_list.dart";
import "contacts_entry.dart";
import "contacts_model.dart";


/// Tela de contatos
class Contacts extends StatelessWidget {
  const Contacts({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ContactsModel>(
        create: (context) {
          ContactsModel model = ContactsModel();
          model.loadData("contacts", ContactsDBWorker.db);
          return model;
        },
        child: Selector<ContactsModel, int>(
            selector: (context, model) => model.stackIndex,
            builder: (context, stackIndex, child) {
              return IndexedStack(
                  index: stackIndex,
                  children: [
                    ContactsList(),
                    ContactsEntry()
                  ]
              );
            }
        )
    );
  }
}
