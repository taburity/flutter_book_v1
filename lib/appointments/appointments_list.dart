import "package:flutter/material.dart";
import 'package:flutter_slidable/flutter_slidable.dart';
import "package:intl/intl.dart";
import "package:flutter_calendar_carousel/flutter_calendar_carousel.dart";
import "package:provider/provider.dart";
import "appointments_dbworker.dart";
import "appointments_model.dart";

/// Sub-tela de listagem de compromissos
class AppointmentsList extends StatelessWidget {
  const AppointmentsList({super.key});

  @override
  @override
  Widget build(BuildContext context) {
    print("## AppointmentsList.build()");

    return Scaffold(
        floatingActionButton: FloatingActionButton(
          child: Icon(Icons.add, color: Colors.white),
          onPressed: () {
            AppointmentsModel model = context.read<AppointmentsModel>();
            DateTime now = DateTime.now();
            model.entityBeingEdited = Appointment(
                title: '',
                description: '',
                apptDate: "${now.year},${now.month},${now.day}"
            );
            model.setChosenDate(
                DateFormat.yMMMMd("en_US").format(now.toLocal())
            );
            model.setApptTime('');
            model.setStackIndex(1);
          },
        ),
        body: Consumer<AppointmentsModel>(
          builder: (context, model, child) {
            Map<DateTime, List<Appointment>> markedDateMap = {};
            for (Appointment appointment in model.entityList) {
              List<String> dateParts = appointment.apptDate.split(",");
              DateTime apptDate = DateTime(
                  int.parse(dateParts[0]),
                  int.parse(dateParts[1]),
                  int.parse(dateParts[2])
              );
              markedDateMap.putIfAbsent(apptDate, () => []);
              markedDateMap[apptDate]!.add(appointment);
            }

            return Column(
              children: [
                Expanded(
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 10),
                    child: CalendarCarousel<Appointment>.month(
                      eventsForDate: (DateTime date) {
                        return markedDateMap[date] ?? [];
                      },
                      theme: const CalendarCarouselThemeData(
                        marker: CalendarMarkerStyle(color: Colors.blue),
                      ),
                      onDateSelected: (DateTime inDate, List<Appointment> inEvents) {
                        _showAppointments(inDate, context);
                      },
                    ),
                  ),
                ),
              ],
            );
          }
        )
    );
  }

  /// Show a bottom sheet to see the appointments for the selected day.
  ///
  /// @param inDate    The date selected.
  /// @param inContext The build context of the parent widget.
  /// Show a bottom sheet to see the appointments for the selected day.
  void _showAppointments(DateTime inDate, BuildContext inContext) {
    AppointmentsModel model = inContext.read<AppointmentsModel>();
    showModalBottomSheet(
      context: inContext,
      builder: (BuildContext context) {
        return ChangeNotifierProvider<AppointmentsModel>.value(
          value: model,
          child: Consumer<AppointmentsModel>(
            builder: (context, model, child) {
              List appointments = model.entityList
                  .where((appointment) =>
              appointment.apptDate ==
                  "${inDate.year},${inDate.month},${inDate.day}")
                  .toList();

              return Scaffold(
                body: Padding(
                  padding: EdgeInsets.all(10),
                  child: Column(
                    children: [
                      Text(
                          DateFormat.yMMMMd("en_US").format(inDate.toLocal()),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 24
                          )
                      ),
                      Divider(),
                      Expanded(
                        child: ListView.builder(
                          itemCount: appointments.length,
                          itemBuilder: (BuildContext inBuildContext, int inIndex) {
                            Appointment appointment = appointments[inIndex];
                            String apptTime = "";
                            if (appointment.apptTime != null) {
                              List<String> timeParts = appointment.apptTime!.split(",");
                              TimeOfDay at = TimeOfDay(
                                  hour: int.parse(timeParts[0]),
                                  minute: int.parse(timeParts[1])
                              );
                              apptTime = " (${at.format(context)})";
                            }

                            return Slidable(
                              key: ValueKey(appointment.id),
                              endActionPane: ActionPane(
                                motion: ScrollMotion(),
                                extentRatio: 0.25,
                                children: [
                                  SlidableAction(
                                    onPressed: (context) =>
                                        _deleteAppointment(inBuildContext, appointment, model),
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                    icon: Icons.delete,
                                    label: 'Delete',
                                  ),
                                ],
                              ),
                              child: Container(
                                margin: EdgeInsets.only(bottom: 8),
                                color: Colors.grey.shade300,
                                child: ListTile(
                                  title: Text("${appointment.title}$apptTime"),
                                  subtitle: Text(appointment.description),
                                  onTap: () {
                                    _editAppointment(context, appointment, model);
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          )
        );
      },
    );
  }

  /// Handle taps on an appointment to trigger editing.
  ///
  /// @param inContext     The BuildContext of the parent widget.
  /// @param inAppointment The Appointment being edited.
  void _editAppointment(BuildContext inContext, Appointment inAppointment, AppointmentsModel inModel) async {
    print("## AppointmentsList._editAppointment(): inAppointment = $inAppointment");
    inModel.entityBeingEdited = await AppointmentsDBWorker.db.get(inAppointment.id!);
    if (inModel.entityBeingEdited.apptDate == null) {
      inModel.setChosenDate('');
    } else {
      List dateParts = inModel.entityBeingEdited.apptDate.split(",");
      DateTime apptDate = DateTime(
        int.parse(dateParts[0]), int.parse(dateParts[1]), int.parse(dateParts[2])
      );
      inModel.setChosenDate(
        DateFormat.yMMMMd("en_US").format(apptDate.toLocal())
      );
    }
    if (inModel.entityBeingEdited.apptTime == null) {
      inModel.setApptTime('');
    } else {
      List timeParts = inModel.entityBeingEdited.apptTime.split(",");
      TimeOfDay apptTime = TimeOfDay(
        hour : int.parse(timeParts[0]), minute : int.parse(timeParts[1])
      );
      inModel.setApptTime(apptTime.format(inContext));
    }
    inModel.setStackIndex(1);
    Navigator.pop(inContext);
  }

  /// Show a dialog requesting delete confirmation.
  ///
  /// @param  inContext     The parent build context.
  /// @param  inAppointment The appointment (potentially) being deleted.
  /// @return               Future.
  Future _deleteAppointment(BuildContext inContext, Appointment inAppointment, AppointmentsModel inModel) async {
    print("## AppointmentsList._deleteAppointment(): inAppointment = $inAppointment");
    return showDialog(
      context : inContext,
      barrierDismissible : false,
      builder : (BuildContext inAlertContext) {
        return AlertDialog(
          title : Text("Delete Appointment"),
          content : Text("Are you sure you want to delete ${inAppointment.title}?"),
          actions : [
            ElevatedButton(child : Text("Cancel"),
              onPressed: () {
                //Apenas omite a janela
                Navigator.of(inAlertContext).pop();
              }
            ),
            ElevatedButton(child : Text("Delete"),
              onPressed : () async {
                // Remove da base de dados, omite a caixa de diálogo, exibe mensagem informando a remoção e recarrega a listagem
                await AppointmentsDBWorker.db.delete(inAppointment.id!);
                Navigator.of(inAlertContext).pop();
                ScaffoldMessenger.of(inContext).showSnackBar(
                  SnackBar(
                    backgroundColor : Colors.red,
                    duration : Duration(seconds : 2),
                    content : Text("Appointment deleted")
                  )
                );
                // Atualiza a listagem de compromissos
                inModel.loadData("appointments", AppointmentsDBWorker.db);
              }
            )
          ]
        );
      }
    );
  }


}
