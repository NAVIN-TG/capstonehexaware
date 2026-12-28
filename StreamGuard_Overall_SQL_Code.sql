/*
STREAMGUARD - COMPLETE SQL SERVER SCRIPT
Database: StreamGuardDB
Purpose: Sprint 1 database layer and the additional SQL tasks completed during practice.

IMPORTANT:
- This is a consolidated reference script.
- It is designed for a NEW/EMPTY StreamGuardDB database.
- If you already populated your database using the earlier step-by-step scripts,
  do NOT rerun the sample-data INSERT section, or you will create duplicates.
- Run sections in order. SQL Server Agent job creation requires SQL Server Agent
  to be installed and running, and suitable permissions.
*/

IF DB_ID(N'StreamGuardDB') IS NULL
    CREATE DATABASE StreamGuardDB;
GO

USE StreamGuardDB;
GO

/* =========================================================
   1. TABLES
   ========================================================= */

IF OBJECT_ID(N'dbo.Streamer', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Streamer
    (
        StreamerID INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Streamer PRIMARY KEY,
        ChannelName NVARCHAR(100) NOT NULL,
        Email NVARCHAR(100) NOT NULL
            CONSTRAINT UQ_Streamer_Email UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.Viewer', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Viewer
    (
        ViewerID INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Viewer PRIMARY KEY,
        Username NVARCHAR(50) NOT NULL
            CONSTRAINT UQ_Viewer_Username UNIQUE,
        Email NVARCHAR(100) NULL
    );
END;
GO

IF OBJECT_ID(N'dbo.Stream', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Stream
    (
        StreamID INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Stream PRIMARY KEY,
        StreamerID INT NOT NULL,
        Title NVARCHAR(150) NOT NULL,
        StartedAt DATETIME2 NOT NULL,
        EndedAt DATETIME2 NULL,
        Status NVARCHAR(20) NOT NULL
            CONSTRAINT DF_Stream_Status DEFAULT (N'Live'),
        CONSTRAINT FK_Stream_Streamer
            FOREIGN KEY (StreamerID) REFERENCES dbo.Streamer(StreamerID),
        CONSTRAINT CK_Stream_Status
            CHECK (Status IN (N'Live', N'Ended', N'Paused'))
    );
END;
GO

IF OBJECT_ID(N'dbo.ChatMessage', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatMessage
    (
        MessageID BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_ChatMessage PRIMARY KEY,
        StreamID INT NOT NULL,
        ViewerID INT NOT NULL,
        Content NVARCHAR(500) NOT NULL,
        PostedAt DATETIME2(6) NOT NULL,
        Status NVARCHAR(20) NOT NULL
            CONSTRAINT DF_ChatMessage_Status DEFAULT (N'Visible'),
        CONSTRAINT FK_ChatMessage_Stream
            FOREIGN KEY (StreamID) REFERENCES dbo.Stream(StreamID),
        CONSTRAINT FK_ChatMessage_Viewer
            FOREIGN KEY (ViewerID) REFERENCES dbo.Viewer(ViewerID),
        CONSTRAINT CK_ChatMessage_Status
            CHECK (Status IN (N'Visible', N'Hidden', N'Escalated'))
    );

    CREATE INDEX IX_ChatMessage_StreamID_PostedAt
        ON dbo.ChatMessage(StreamID, PostedAt);
END;
GO

IF OBJECT_ID(N'dbo.ModerationAction', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ModerationAction
    (
        ActionID INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_ModerationAction PRIMARY KEY,
        MessageID BIGINT NOT NULL,
        ActionType NVARCHAR(20) NOT NULL,
        Reason NVARCHAR(200) NULL,
        ActedAt DATETIME2(6) NOT NULL,
        CONSTRAINT FK_ModerationAction_ChatMessage
            FOREIGN KEY (MessageID) REFERENCES dbo.ChatMessage(MessageID),
        CONSTRAINT CK_ModerationAction_ActionType
            CHECK (ActionType IN (N'Hide', N'Allow', N'E​​scalate', N'Ban'))
    );
END;
GO

IF OBJECT_ID(N'dbo.BannedTerm', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BannedTerm
    (
        TermID INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_BannedTerm PRIMARY KEY,
        Term NVARCHAR(100) NOT NULL
            CONSTRAINT UQ_BannedTerm_Term UNIQUE,
        Severity NVARCHAR(20) NOT NULL,
        CONSTRAINT CK_BannedTerm_Severity
            CHECK (Severity IN (N'Low', N'Medium', N'High', N'Critical'))
    );
END;
GO

/* =========================================================
   2. SAMPLE DATA
   Run this section only if the tables are empty.
   Minimum 10 rows in each table and 200 ChatMessage rows.
   ========================================================= */

IF NOT EXISTS (SELECT 1 FROM dbo.Streamer)
BEGIN
    INSERT INTO dbo.Streamer (ChannelName, Email)
    VALUES
    (N'GamingWithRaj', N'raj@example.com'),
    (N'TechTalks', N'tech@example.com'),
    (N'ProGamer', N'pro@example.com'),
    (N'MusicLive', N'music@example.com'),
    (N'CodeStream', N'code@example.com'),
    (N'GameZone', N'gamezone@example.com'),
    (N'CreatorHub', N'creator@example.com'),
    (N'LiveArena', N'arena@example.com'),
    (N'DailyBytes', N'bytes@example.com'),
    (N'PixelWorld', N'pixel@example.com');
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Viewer)
BEGIN
    INSERT INTO dbo.Viewer (Username, Email)
    VALUES
    (N'Viewer01', N'viewer01@example.com'),
    (N'Viewer02', N'viewer02@example.com'),
    (N'Viewer03', N'viewer03@example.com'),
    (N'Viewer04', N'viewer04@example.com'),
    (N'Viewer05', N'viewer05@example.com'),
    (N'Viewer06', N'viewer06@example.com'),
    (N'Viewer07', N'viewer07@example.com'),
    (N'Viewer08', N'viewer08@example.com'),
    (N'Viewer09', N'viewer09@example.com'),
    (N'Viewer10', N'viewer10@example.com');
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Stream)
BEGIN
    INSERT INTO dbo.Stream (StreamerID, Title, StartedAt, EndedAt, Status)
    SELECT StreamerID,
           CONCAT(N'Live Session ', StreamerID),
           DATEADD(HOUR, -StreamerID, SYSDATETIME()),
           NULL,
           N'Live'
    FROM dbo.Streamer;
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ChatMessage)
BEGIN
    ;WITH Numbers AS
    (
        SELECT TOP (200)
               ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.all_objects a
        CROSS JOIN sys.all_objects b
    )
    INSERT INTO dbo.ChatMessage (StreamID, ViewerID, Content, PostedAt, Status)
    SELECT
        ((n - 1) % 10) + 1,
        ((n - 1) % 10) + 1,
        CONCAT(N'Sample chat message ', n),
        DATEADD(SECOND, n, CONVERT(DATETIME2(6), '2026-12-26T10:00:00')),
        N'Visible'
    FROM Numbers;
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ModerationAction)
BEGIN
    INSERT INTO dbo.ModerationAction (MessageID, ActionType, Reason, ActedAt)
    SELECT TOP (10)
           MessageID,
           CASE
             WHEN MessageID % 4 = 0 THEN N'Hide'
             WHEN MessageID % 4 = 1 THEN N'Allow'
             WHEN MessageID % 4 = 2 THEN N'E​​scalate'
             ELSE N'Ban'
           END,
           N'Sample moderation action',
           DATEADD(MINUTE, CONVERT(INT, MessageID), SYSDATETIME())
    FROM dbo.ChatMessage
    ORDER BY MessageID;
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.BannedTerm)
BEGIN
    INSERT INTO dbo.BannedTerm (Term, Severity)
    VALUES
    (N'spam', N'Low'),
    (N'abuse', N'Medium'),
    (N'threat', N'High'),
    (N'malicious', N'Critical'),
    (N'fake-link', N'Medium'),
    (N'insult', N'Low'),
    (N'hate-speech', N'Critical'),
    (N'harassment', N'High'),
    (N'scam', N'High'),
    (N'bot-spam', N'Medium');
END;
GO

/* =========================================================
   3. VERIFICATION QUERIES
   ========================================================= */

SELECT N'Streamer' AS TableName, COUNT(*) AS TotalRows FROM dbo.Streamer
UNION ALL SELECT N'Viewer', COUNT(*) FROM dbo.Viewer
UNION ALL SELECT N'Stream', COUNT(*) FROM dbo.Stream
UNION ALL SELECT N'ChatMessage', COUNT(*) FROM dbo.ChatMessage
UNION ALL SELECT N'ModerationAction', COUNT(*) FROM dbo.ModerationAction
UNION ALL SELECT N'BannedTerm', COUNT(*) FROM dbo.BannedTerm;
GO

/* =========================================================
   4. REPORT QUERIES
   ========================================================= */

-- Report 1: Total streams per streamer
SELECT st.StreamerID, st.ChannelName, COUNT(s.StreamID) AS TotalStreams
FROM dbo.Streamer st
LEFT JOIN dbo.Stream s ON s.StreamerID = st.StreamerID
GROUP BY st.StreamerID, st.ChannelName
ORDER BY TotalStreams DESC;
GO

-- Report 2: Total chat messages per stream
SELECT s.StreamID, s.Title, COUNT(cm.MessageID) AS TotalMessages
FROM dbo.Stream s
LEFT JOIN dbo.ChatMessage cm ON cm.StreamID = s.StreamID
GROUP BY s.StreamID, s.Title
ORDER BY TotalMessages DESC;
GO

-- Report 3: Moderation action summary
SELECT ActionType, COUNT(*) AS TotalActions
FROM dbo.ModerationAction
GROUP BY ActionType
ORDER BY TotalActions DESC;
GO

-- Report 4: Banned terms by severity
SELECT Severity, COUNT(*) AS TotalTerms
FROM dbo.BannedTerm
GROUP BY Severity
ORDER BY TotalTerms DESC;
GO

/* =========================================================
   5. VIEWS
   ========================================================= */

CREATE OR ALTER VIEW dbo.vw_StreamerDetails
AS
SELECT st.StreamerID, st.ChannelName, st.Email,
       s.StreamID, s.Title, s.StartedAt, s.EndedAt, s.Status
FROM dbo.Streamer st
LEFT JOIN dbo.Stream s ON s.StreamerID = st.StreamerID;
GO

CREATE OR ALTER VIEW dbo.vw_ChatMessageDetails
AS
SELECT cm.MessageID, cm.Content, cm.PostedAt, cm.Status,
       s.StreamID, s.Title,
       v.ViewerID, v.Username
FROM dbo.ChatMessage cm
INNER JOIN dbo.Stream s ON s.StreamID = cm.StreamID
INNER JOIN dbo.Viewer v ON v.ViewerID = cm.ViewerID;
GO

CREATE OR ALTER VIEW dbo.vw_ModerationReport
AS
SELECT ma.ActionID, ma.ActionType, ma.Reason, ma.ActedAt,
       cm.MessageID, cm.Content, cm.Status, cm.StreamID, cm.ViewerID
FROM dbo.ModerationAction ma
INNER JOIN dbo.ChatMessage cm ON cm.MessageID = ma.MessageID;
GO

/* =========================================================
   6. STORED PROCEDURES
   ========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_GetMessagesByStream
    @StreamID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT MessageID, StreamID, ViewerID, Content, PostedAt, Status
    FROM dbo.ChatMessage
    WHERE StreamID = @StreamID
    ORDER BY PostedAt;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetModerationActions
    @ActionType NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT ActionID, MessageID, ActionType, Reason, ActedAt
    FROM dbo.ModerationAction
    WHERE ActionType = @ActionType
    ORDER BY ActedAt DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetStreamStatistics
AS
BEGIN
    SET NOCOUNT ON;

    SELECT s.StreamID, s.Title, s.Status,
           COUNT(cm.MessageID) AS TotalMessages,
           SUM(CASE WHEN cm.Status = N'Hidden' THEN 1 ELSE 0 END) AS HiddenMessages,
           SUM(CASE WHEN cm.Status = N'Escalated' THEN 1 ELSE 0 END) AS EscalatedMessages
    FROM dbo.Stream s
    LEFT JOIN dbo.ChatMessage cm ON cm.StreamID = s.StreamID
    GROUP BY s.StreamID, s.Title, s.Status
    ORDER BY s.StreamID;
END;
GO

/* =========================================================
   7. CURSOR PROCEDURE
   ========================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_CursorStreamMessageSummary
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @StreamID INT;
    DECLARE @MessageCount INT;

    DECLARE stream_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT StreamID FROM dbo.Stream ORDER BY StreamID;

    CREATE TABLE #StreamSummary
    (
        StreamID INT,
        TotalMessages INT
    );

    OPEN stream_cursor;
    FETCH NEXT FROM stream_cursor INTO @StreamID;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @MessageCount = COUNT(*)
        FROM dbo.ChatMessage
        WHERE StreamID = @StreamID;

        INSERT INTO #StreamSummary (StreamID, TotalMessages)
        VALUES (@StreamID, @MessageCount);

        FETCH NEXT FROM stream_cursor INTO @StreamID;
    END;

    CLOSE stream_cursor;
    DEALLOCATE stream_cursor;

    SELECT StreamID, TotalMessages
    FROM #StreamSummary
    ORDER BY StreamID;
END;
GO

/* =========================================================
   8. TRIGGERS
   These triggers map moderation action types to message status.
   ========================================================= */

CREATE OR ALTER TRIGGER dbo.trg_UpdateMessageStatus_Insert
ON dbo.ModerationAction
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE cm
    SET cm.Status =
        CASE i.ActionType
            WHEN N'Hide' THEN N'Hidden'
            WHEN N'E​​scalate' THEN N'Escalated'
            WHEN N'Allow' THEN N'Visible'
            ELSE cm.Status
        END
    FROM dbo.ChatMessage cm
    INNER JOIN inserted i ON i.MessageID = cm.MessageID
    WHERE i.ActionType IN (N'Hide', N'E​​scalate', N'Allow');
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_UpdateMessageStatus_Update
ON dbo.ModerationAction
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE cm
    SET cm.Status =
        CASE i.ActionType
            WHEN N'Hide' THEN N'Hidden'
            WHEN N'E​​scalate' THEN N'Escalated'
            WHEN N'Allow' THEN N'Visible'
            ELSE cm.Status
        END
    FROM dbo.ChatMessage cm
    INNER JOIN inserted i ON i.MessageID = cm.MessageID
    WHERE i.ActionType IN (N'Hide', N'E​​scalate', N'Allow');
END;
GO

/* =========================================================
   9. TEST EXECUTIONS
   ========================================================= */

EXEC dbo.usp_GetStreamStatistics;
GO

EXEC dbo.usp_GetMessagesByStream @StreamID = 1;
GO

EXEC dbo.usp_GetModerationActions @ActionType = N'Hide';
GO

EXEC dbo.usp_CursorStreamMessageSummary;
GO

SELECT * FROM dbo.vw_StreamerDetails;
SELECT * FROM dbo.vw_ChatMessageDetails;
SELECT * FROM dbo.vw_ModerationReport;
GO

/* =========================================================
   10. SQL SERVER AGENT JOB (OPTIONAL)
   Execute this section in msdb context, if SQL Server Agent is available.
   ========================================================= */

USE msdb;
GO

IF NOT EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'StreamGuard_Cursor_Job')
BEGIN
    EXEC dbo.sp_add_job
        @job_name = N'StreamGuard_Cursor_Job',
        @enabled = 1,
        @description = N'Runs the StreamGuard cursor message summary procedure.';

    EXEC dbo.sp_add_jobstep
        @job_name = N'StreamGuard_Cursor_Job',
        @step_name = N'Execute_Cursor_Procedure',
        @subsystem = N'TSQL',
        @database_name = N'StreamGuardDB',
        @command = N'EXEC dbo.usp_CursorStreamMessageSummary;';

    EXEC dbo.sp_add_jobserver
        @job_name = N'StreamGuard_Cursor_Job';
END;
GO

USE StreamGuardDB;
GO

/* =========================================================
   11. FINAL CHECKS
   ========================================================= */

SELECT name AS TableName
FROM sys.tables
ORDER BY name;

SELECT name AS ViewName
FROM sys.views
ORDER BY name;

SELECT name AS StoredProcedureName
FROM sys.procedures
WHERE is_ms_shipped = 0
ORDER BY name;

SELECT name AS TriggerName
FROM sys.triggers
ORDER BY name;
GO
