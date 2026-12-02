# User guide

## Overview

Poschtilischte ("Gemeinsam einkaufen") is a web application for shared
shopping lists. Users create lists, assign them to other users and check off
items while shopping. Changes are shown to all related users in realtime.
Administrators additionally manage the user accounts.

## Login and logout

1. Open the application (in development `http://localhost:5173`). Without a
   session you are redirected to the login page.
2. Enter "Benutzername" and "Passwort" and press "Anmelden".
3. Invalid credentials are shown directly below the heading "Anmelden".
4. Press "Abmelden" in the app bar to end the session.

![Login page](images/user-guide/01-login.png)

## Dashboard

After login the dashboard "Meine Einkaufslisten" shows all lists you are
responsible for or assigned to (administrators see all lists). Lists are
grouped into "Offen" and "Abgeschlossen" and sorted by due date. Each card has
a status chip: "Offen", "Überfällig" or "Abgeschlossen".

- "Aktualisieren" reloads the lists.
- "Neue Liste" creates a list.
- Select a list title to open the shopping view.
- "Bearbeiten" on a card edits the list.

![Dashboard](images/user-guide/02-dashboard.png)

## Create and edit lists

1. Press "Neue Liste" (or "Bearbeiten" on an existing card, titled "Liste
   bearbeiten").
2. Fill in "Titel" and "Fälligkeitsdatum".
3. Choose the person in "Verantwortlich" (default: you).
4. Tick the users under "Zugewiesen" who should see and edit the list.
5. Press "Speichern", or "Abbrechen" to discard. The dashboard opens again.

Validation errors are shown below the matching field.

![List form](images/user-guide/03-list-form.png)

## Shopping

Open a list from the dashboard. The view is optimized for phones: it shows
the progress ("1 von 3 Artikeln eingekauft"), the item form and all items.

- Add an item: enter "Artikel" and "Menge", press "Hinzufügen".
- Check off an item with its checkbox ("<Artikel> als eingekauft markieren");
  uncheck it to undo.
- Edit or delete an item with the buttons "<Artikel> bearbeiten" and
  "<Artikel> löschen".
- "Liste bearbeiten" opens the list form, "Zurück zu den Listen" returns to
  the dashboard.

![Shopping list on a phone](images/user-guide/04-shopping-mobile.png)

After checking off "Brot" the progress counter and the item state change:

![Item checked off](images/user-guide/05-shopping-item-checked.png)

### Realtime updates

When another user adds, edits, checks off or deletes an item, the open list
updates without reloading. Other list changes (new assignment, edited list)
appear as a short notification and the dashboard refreshes in the background.
Only the responsible user and assigned users receive these updates.

## Administration

Only administrators see the link "Benutzer" in the app bar (`/admin/users`);
everyone else is redirected to the dashboard.

- Create: enter "Benutzername", "Passwort" and "Rolle" ("Benutzer" or "Admin")
  under "Neuer Benutzer" and press "Anlegen".
- "Bearbeiten": change username and role.
- "Passwort zurücksetzen": set a new password.
- "Löschen": delete a user after confirming with "Endgültig löschen".

Your own account is marked "(du)"; it cannot be deleted and its role cannot be
changed.

![User administration](images/user-guide/06-admin-users.png)
