# WSP-ATR parent/child: decide childhood from the linkage, not the SDF organisation

Status: implemented on main (uncommitted) 2026-12-01; not yet on prodnov30. Proposed 2026-12-01.

## Rule

A business partner is a **child** when it has an active `ZZOrganisationLinkage` row pointing at
a parent (`bpartner_parent_id`). The flag `ZZ_Parent_Uploads` says what kind of child it is:

| Stored flag | Meaning | Effect on the parent |
|---|---|---|
| `Y` | Parent uploads for it | Its figures are in the parent's own return. The child may not upload or submit. |
| `N` / NULL | Separate WSP-ATR | The child files its own return. The parent consolidates it, and may only submit once the child has submitted. |

The child's SDF organisation (`ZZSdfOrganisation`, and its `ZZ_DocStatus`) must **not** decide
whether it is a child. It may be created later.

## Where the code looks at the child's SDF org today

All six checks inner-join the child's `ZZSdfOrganisation` and most require it to be `AP`.
A child without one (or not yet approved) silently stops being a child.

| # | Method | File | Used for |
|---|---|---|---|
| 1 | `isParentOrganisation` | `form/WspAtrUploadsADForm.java:388` | Creating/showing the parent's Draft row; Submit rule |
| 2 | `anyChildHasImportedStatus` | `form/WspAtrUploadsADForm.java:433` | Showing the parent row when a child has imported |
| 3 | `isParentOrganisationTypeForSubmitted` | `repo/WspAtrUploadsRepository.java:124` | Independent/Consolidated print prompt |
| 4 | `isChildWithParentUploads` | `repo/WspAtrUploadsRepository.java:291` | Disabling a child's uploads and Submit |
| 5 | `findChildOrgsNotSubmitted` | `repo/WspAtrUploadsRepository.java:330` | Blocking parent Submit / consolidated print (MQA-406) |
| 6 | `rebuildSubLevyOrgLinks` | `form/WspAtrSubmittedADForm.java:1262` | Consolidation set `ZZ_WSP_ATR_Sub_Levy_Orgs` |

## Proposed SQL

### 1. isParentOrganisation

The parent's own SDF org stays (it is the org on the form). The child is now the business
partner on the linkage.

```sql
SELECT 1
FROM adempiere.zzsdforganisation parent_so
JOIN adempiere.zzorganisationlinkage l
  ON l.bpartner_parent_id = parent_so.c_bpartner_id
JOIN adempiere.c_bpartner child_bp
  ON child_bp.c_bpartner_id = l.c_bpartner_id
WHERE parent_so.zzsdforganisation_id = ?
  AND parent_so.isactive = 'Y'
  AND COALESCE(parent_so.zz_docstatus, '') = 'AP'
  AND l.isactive = 'Y'
  AND child_bp.isactive = 'Y'
  AND COALESCE(l.zz_parent_uploads, 'N') = 'N'
LIMIT 1
```

Removed: `JOIN zzsdforganisation child_so`, `child_so.isactive = 'Y'`,
`COALESCE(child_so.zz_docstatus,'') = 'AP'`.

### 2. anyChildHasImportedStatus

This one looks for a child's *submission*, and submissions hang off an SDF org, so the child
org join stays. Only the status filters go: an imported submission is evidence enough, whatever
the org's approval state is now. A child with no SDF org simply has no submission and is skipped.

```sql
SELECT child_so.zzsdforganisation_id
FROM adempiere.zzsdforganisation parent_so
JOIN adempiere.zzorganisationlinkage l
  ON l.bpartner_parent_id = parent_so.c_bpartner_id
JOIN adempiere.zzsdforganisation child_so
  ON child_so.c_bpartner_id = l.c_bpartner_id
WHERE parent_so.zzsdforganisation_id = ?
  AND parent_so.isactive = 'Y'
  AND COALESCE(parent_so.zz_docstatus, '') = 'AP'
  AND l.isactive = 'Y'
  AND COALESCE(l.zz_parent_uploads, 'N') = 'N'
```

Removed: `child_so.isactive = 'Y'`, `COALESCE(child_so.zz_docstatus,'') = 'AP'`.

### 3. isParentOrganisationTypeForSubmitted

```sql
SELECT CASE
WHEN UPPER(COALESCE(bp.zzorganisationtype, '')) = 'PARENT'
 AND EXISTS (
       SELECT 1
       FROM adempiere.zzorganisationlinkage l
       JOIN adempiere.c_bpartner child_bp
         ON child_bp.c_bpartner_id = l.c_bpartner_id
       WHERE l.bpartner_parent_id = bp.c_bpartner_id
         AND l.isactive = 'Y'
         AND child_bp.isactive = 'Y'
         AND COALESCE(l.zz_parent_uploads, 'N') = 'N'
     ) THEN 1
ELSE 0 END
FROM adempiere.zz_wsp_atr_submitted s
JOIN adempiere.zzsdforganisation so
  ON so.zzsdforganisation_id = s.zzsdforganisation_id
JOIN adempiere.c_bpartner bp
  ON bp.c_bpartner_id = so.c_bpartner_id
WHERE s.zz_wsp_atr_submitted_id = ?
```

Removed: `JOIN zzsdforganisation child_so` and its active/AP filters.

### 4. isChildWithParentUploads

The input is the child's SDF org id (the org on the form), so `child_so` is only used to get
its business partner. Its status, and the parent's SDF org, no longer matter.

```sql
SELECT 1
FROM adempiere.zzsdforganisation child_so
JOIN adempiere.zzorganisationlinkage l
  ON l.c_bpartner_id = child_so.c_bpartner_id
JOIN adempiere.c_bpartner parent_bp
  ON parent_bp.c_bpartner_id = l.bpartner_parent_id
WHERE child_so.zzsdforganisation_id = ?
  AND l.isactive = 'Y'
  AND parent_bp.isactive = 'Y'
  AND COALESCE(l.zz_parent_uploads, 'N') = 'Y'
LIMIT 1
```

Removed: `child_so.isactive`, `child_so.zz_docstatus = 'AP'`, `JOIN zzsdforganisation parent_so`
and its active/AP filters.

### 5. findChildOrgsNotSubmitted (the important one)

Today it reads `ZZ_WSP_ATR_Sub_Levy_Orgs`, which stores SDF org ids. A separate-WSP-ATR child
with no SDF org is never in that table, so it never blocks the parent. Read the linkage instead,
and look for the child's submission through any of its SDF orgs.

```sql
SELECT DISTINCT bp.value
FROM adempiere.zz_wsp_atr_submitted ps
JOIN adempiere.zzsdforganisation pso
  ON pso.zzsdforganisation_id = ps.zzsdforganisation_id
JOIN adempiere.zzorganisationlinkage l
  ON l.bpartner_parent_id = pso.c_bpartner_id
JOIN adempiere.c_bpartner bp
  ON bp.c_bpartner_id = l.c_bpartner_id
WHERE ps.zz_wsp_atr_submitted_id = ?
  AND l.isactive = 'Y'
  AND bp.isactive = 'Y'
  AND COALESCE(l.zz_parent_uploads, 'N') = 'N'
  AND NOT EXISTS (
        SELECT 1
        FROM adempiere.zz_wsp_atr_submitted s
        JOIN adempiere.zzsdforganisation so
          ON so.zzsdforganisation_id = s.zzsdforganisation_id
        WHERE so.c_bpartner_id = l.c_bpartner_id
          AND s.isactive = 'Y'
          AND s.zz_finyear_id = ps.zz_finyear_id
          AND s.zz_docstatus IN ('SU','VE','EV','RE','RA','AP')   -- built from the X_ constants as today
      )
ORDER BY bp.value
```

`DISTINCT` because Prod has duplicate linkage rows (B4 showed SALARIA twice).
A non-parent has no `N` links, so it still returns empty.

### 6. rebuildSubLevyOrgLinks

No change to which children are picked: the consolidation set feeds the report, and a child with
no SDF org has no data to consolidate. When its SDF org is created later, the existing
`resyncSubLevyOrgs` on page load (Draft/Imported) picks it up.

One small bug to fix while here: `so.zz_docStatus <> 'UnSdfOrg'` drops every child org whose
status is NULL (NULL `<>` anything is not true). Change it to:

```sql
   AND COALESCE(so.zz_docstatus, '') <> 'UnSdfOrg'
```

## Effect on CHAMOTTE HOLDINGS (L010711986)

| Child | Flag | SDF org | Today | After |
|---|---|---|---|---|
| ANGLOVAAL GROUP MINES L010717595 | Y | none | Ignored (correct by luck: Y children never affect the parent) | Same for the parent. When its SDF org is created it is blocked from upload/submit straight away, even before it is approved. |
| STEMMET ESTATE LATE L010714139 | N | none | Not a child, so CHAMOTTE is **not** a parent | CHAMOTTE becomes a consolidating parent (gets its Draft row, Consolidated print prompt). **Submit is blocked until STEMMET submits**, which it cannot do until it has an SDF org. |

The STEMMET outcome follows the rule, but it means CHAMOTTE cannot submit at all until either
STEMMET gets an SDF org and submits, or its link is changed to "parent uploads" (`Y`).

Two other consequences to accept:
- A `Y` child whose **parent** has no approved SDF org is still blocked from submitting
  (rule 4 no longer checks the parent's org), so nobody can submit for it.
- Parents with a blank `ZZOrganisationType` (17 on Prod) still get no Consolidated print (rule 3)
  but are blocked on Submit (rule 5). Unchanged by this proposal; still needs a data decision.

## Impact query (run on Prod before deploying)

Lists every parent whose treatment changes: parents that will start being consolidating parents,
and the separate children that will start blocking them.

```sql
SELECT pbp.value AS parent_sdl, pbp.name AS parent_name,
       pbp.zzorganisationtype AS parent_type,
       cbp.value AS child_sdl, cbp.name AS child_name,
       COALESCE(l.zz_parent_uploads, 'N') AS parent_uploads,
       EXISTS (SELECT 1 FROM adempiere.zzsdforganisation cso
               WHERE cso.c_bpartner_id = cbp.c_bpartner_id
                 AND cso.isactive = 'Y' AND cso.zz_docstatus = 'AP') AS child_has_ap_sdf_org,
       EXISTS (SELECT 1 FROM adempiere.zzsdforganisation cso
               WHERE cso.c_bpartner_id = cbp.c_bpartner_id) AS child_has_any_sdf_org
FROM adempiere.zzorganisationlinkage l
JOIN adempiere.c_bpartner pbp ON pbp.c_bpartner_id = l.bpartner_parent_id
JOIN adempiere.c_bpartner cbp ON cbp.c_bpartner_id = l.c_bpartner_id
WHERE l.isactive = 'Y'
  AND cbp.isactive = 'Y'
  AND NOT EXISTS (SELECT 1 FROM adempiere.zzsdforganisation cso
                  WHERE cso.c_bpartner_id = cbp.c_bpartner_id
                    AND cso.isactive = 'Y' AND cso.zz_docstatus = 'AP')
ORDER BY pbp.value, cbp.value;
```

Rows with `parent_uploads = N` are parents that become blocked on Submit until that child submits.
