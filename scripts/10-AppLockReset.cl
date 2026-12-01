/* ------------------------------------------------------------------ */
/* Runbook 10 - Accounting module says "an update program is running" */
/* IBM i (AS/400) command reference                                   */
/*                                                                    */
/* These are commands to type on an IBM i command line, one at a      */
/* time. They are not a program to compile.                           */
/*                                                                    */
/* ACCTLIB and APLOCK are example names. Use the library and data     */
/* area your application uses for its "update in progress" flag.      */
/* ------------------------------------------------------------------ */

/* 1. Check the user's messages first. A real error may be waiting.   */
DSPMSG

/* 2. Read the flag. 0 = free. Anything else = flagged as in use.     */
DSPDTAARA DTAARA(ACCTLIB/APLOCK)

/* 3. Make sure nothing is really running before you touch the flag.  */
/*    Look for posting, check runs, or month-end jobs.                */
WRKACTJOB

/*    See whether any job is holding the data area itself.            */
WRKOBJLCK OBJ(ACCTLIB/APLOCK) OBJTYPE(*DTAARA)

/* 4. Preferred fix: use the application's own reset option from its  */
/*    admin menu. It sets the flag back to 0 the way the vendor       */
/*    intended. Read the option name carefully before you press Enter.*/

/* 5. Fallback, IT only, and only after step 3 shows nothing running: */
/*    Decimal data area:                                              */
CHGDTAARA DTAARA(ACCTLIB/APLOCK) VALUE(0)
/*    Character data area:                                            */
/* CHGDTAARA DTAARA(ACCTLIB/APLOCK) VALUE('0')                        */

/* 6. Confirm the value is 0 again, then have the user retry.         */
DSPDTAARA DTAARA(ACCTLIB/APLOCK)
