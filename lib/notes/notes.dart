import "package:flutter/material.dart";
import "package:provider/provider.dart";
import "notes_dbworker.dart";
import "notes_list.dart";
import "notes_entry.dart";
import "notes_model.dart";


/// Tela de notas
class Notes extends StatelessWidget {
  const Notes({super.key});

  @override
  Widget build(BuildContext context) {

    return ChangeNotifierProvider<NotesModel>(
        create: (context) {
          NotesModel model = NotesModel(color: '');
          model.loadData("notes", NotesDBWorker.db);
          return model;
        },

        child: Selector<NotesModel, int>(
            selector: (context, model) => model.stackIndex,
            builder: (context, stackIndex, child) {
              return IndexedStack(
                  index: stackIndex,
                  children: [
                    NotesList(),
                    NotesEntry()
                  ]
              );
            }
        )
    );
  }
}
