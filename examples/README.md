# Automation & Samples

A place for the Chess.com user community to learn ways of automating their data collection

Every example only uses read-only (GET) requests. The Chess.com published data API is read-only and does not require authentication

|Script                           |Description                                                                          |
|---------------------------------|-------------------------------------------------------------------------------------|
|Invoke-PlayerOverviewExample.ps1 |Shows the profile, ratings, clubs, & country of one player                           |
|Invoke-GameArchiveExample.ps1    |Returns (and optionally exports to CSV & PGN) the games a player finished in a month |
|Invoke-ClubOverviewExample.ps1   |Shows the profile of one club, its member counts, & its newest members               |

Each script accepts a `-Contact` parameter that is added to the user agent. Chess.com recommends that every application uses a user agent with contact information, see `Add-ChessUserAgent`

Chess.com API documentation:

- [Published-Data API](https://www.chess.com/news/view/published-data-api)
- [What is the PubAPI and how do I use it?](https://support.chess.com/en/articles/9650547-what-is-the-pubapi-and-how-do-i-use-it)
